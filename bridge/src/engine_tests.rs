//! Drives the C functions the Swift app calls: compile, export and editor services, on the fork's syntax too.

use super::*;

const DOC: &str = r#"#set document(title: [Fork smoke])
= Fork syntax
#let describe(x) = match x { 1 => [one], _ => [other] }
#describe(1), #describe(2), #match 2 { 1 => [a], _ => [b] }

#type point(x, y)
#let p = point(1, 2)
Point #p.x and #p.y.

#show strong: set text(red)
#[#revoke strong
*plain*]

#warichu(open: "(", close: ")")[an inline note in two lines that keeps going]
and the main text goes on.

#pagebreak()
= Normal Typst
#math.equation(block: true, alt: "x squared plus y squared is z squared", $x^2 + y^2 = z^2$)
Some *strong* text with a #link("https://typst.app")[link] and #calc.max(1, 2).
"#;

fn s(x: &str) -> TbStr {
    TbStr::of(x)
}

fn take(b: TbBytes) -> Vec<u8> {
    if b.ptr.is_null() {
        return Vec::new();
    }
    let v = unsafe { std::slice::from_raw_parts(b.ptr, b.len) }.to_vec();
    unsafe { tb_bytes_free(b) };
    v
}

fn text(t: TbStr) -> String {
    unsafe { t.get() }.unwrap_or_default().to_string()
}

struct Fixture {
    rt: *mut TbRuntime,
    w: *mut TbWorld,
    out: PathBuf,
}

impl Fixture {
    fn new(name: &str) -> Self {
        let dir = std::env::temp_dir().join(format!("tb-{name}-{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        std::fs::write(dir.join("main.typ"), DOC).unwrap();
        let root = dir.to_str().unwrap().to_string();
        let index = dir.join("fonts.json").to_str().unwrap().to_string();
        let cache = dir.join("packages").to_str().unwrap().to_string();
        let rt = unsafe { tb_runtime_new(std::ptr::null(), 0, s(&index), s(&cache)) };
        assert!(!rt.is_null(), "runtime created");
        let w = unsafe { tb_world_new(rt, s(&root), s("main.typ"), None, std::ptr::null_mut()) };
        assert!(!w.is_null(), "world created");
        unsafe { tb_world_set_text(w, s("main.typ"), s(DOC)) };
        let out = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("target/engine-smoke");
        std::fs::create_dir_all(&out).unwrap();
        Fixture { rt, w, out }
    }

    fn compile(&self) -> *mut TbSnapshot {
        let snap = unsafe { tb_world_compile(self.w) };
        let count = unsafe { tb_snapshot_diagnostic_count(snap) };
        let diags: Vec<(u8, String)> =
            (0..count).map(|i| unsafe { tb_snapshot_diagnostic(snap, i) }).map(|d| (d.severity, text(d.message))).collect();
        println!("diagnostics: {diags:?}");
        assert!(diags.iter().all(|(sev, _)| *sev != 0), "no errors: {diags:?}");
        snap
    }

    fn completions(&self, path: &str, body: &str) -> Vec<(u8, String)> {
        unsafe { tb_world_set_text(self.w, s(path), s(body)) };
        let c = unsafe { tb_world_complete(self.w, s(path), body.len() as u32, true) };
        assert!(!c.is_null(), "completions for {body:?}");
        let items = (0..unsafe { tb_completions_count(c) })
            .map(|i| unsafe { tb_completions_get(c, i) })
            .map(|c| (c.kind, text(c.label)))
            .collect();
        unsafe { tb_completions_free(c) };
        items
    }

    fn definition(&self, path: &str, body: &str, cursor: usize) -> (u8, String, String) {
        unsafe { tb_world_set_text(self.w, s(path), s(body)) };
        let d = unsafe { tb_world_definition(self.w, s(path), cursor as u32) };
        assert!(!d.is_null(), "definition in {body:?}");
        let found = unsafe { (tb_definition_kind(d), text(tb_definition_name(d)), text(tb_definition_url(d))) };
        unsafe { tb_definition_free(d) };
        found
    }
}

impl Drop for Fixture {
    fn drop(&mut self) {
        unsafe {
            tb_world_free(self.w);
            tb_runtime_free(self.rt);
        }
    }
}

fn export_pdf(snap: *const TbSnapshot, standard: u8, ranges: &[u32]) -> (bool, Vec<u8>) {
    let mut ok = false;
    let ptr = if ranges.is_empty() { std::ptr::null() } else { ranges.as_ptr() };
    let bytes = take(unsafe { tb_snapshot_export_pdf(snap, standard, ptr, ranges.len() / 2, &mut ok) });
    (ok, bytes)
}

#[test]
fn compiles_and_exports_fork_document() {
    let f = Fixture::new("export");
    let snap = f.compile();
    assert_eq!(unsafe { tb_snapshot_page_count(snap) }, 2, "two pages");
    let page = unsafe { tb_snapshot_page(snap, 0) };
    assert!((page.width_pt - 595.28).abs() < 0.01, "A4 width, got {}", page.width_pt);
    assert!(unsafe { tb_snapshot_outline_count(snap) } >= 2, "both headings in the outline");

    let (mut w, mut h) = (0, 0);
    let mut ok = false;
    let png = take(unsafe { tb_snapshot_render(snap, 0, 2.0, &mut w, &mut h, &mut ok) });
    assert!(ok);
    assert_eq!((w, h), (1191, 1684), "2 px per pt");
    assert_eq!(png.len(), (w * h * 4) as usize, "RGBA pixels");
    assert!(png.chunks(4).any(|p| p[0] < 128), "something dark is drawn");

    let svg = String::from_utf8(take(unsafe { tb_snapshot_svg(snap, 1) })).unwrap();
    assert!(svg.starts_with("<svg"), "SVG of page 2");
    std::fs::write(f.out.join("page2.svg"), &svg).unwrap();

    let pdf = take(unsafe { tb_snapshot_pdf(snap) });
    assert!(pdf.starts_with(b"%PDF-"), "plain PDF");
    std::fs::write(f.out.join("plain.pdf"), &pdf).unwrap();

    for (standard, name) in [(0, "export-plain"), (1, "export-a2b"), (2, "export-a3b"), (3, "export-ua1")] {
        let (ok, bytes) = export_pdf(snap, standard, &[]);
        assert!(ok, "{name}: {}", String::from_utf8_lossy(&bytes));
        assert!(bytes.starts_with(b"%PDF-"), "{name} is a PDF");
        std::fs::write(f.out.join(format!("{name}.pdf")), &bytes).unwrap();
    }

    let (ok, bytes) = export_pdf(snap, 0, &[2, 2]);
    assert!(ok, "page range: {}", String::from_utf8_lossy(&bytes));
    std::fs::write(f.out.join("export-page2.pdf"), &bytes).unwrap();
    let (ok, bytes) = export_pdf(snap, 0, &[2, 0]);
    assert!(ok, "open-ended range: {}", String::from_utf8_lossy(&bytes));
    std::fs::write(f.out.join("export-from2.pdf"), &bytes).unwrap();

    let (ok, bytes) = export_pdf(snap, 3, &[1, 1]);
    assert!(!ok, "PDF/UA with a page range is refused");
    assert!(String::from_utf8_lossy(&bytes).starts_with("An accessible PDF (PDF/UA-1)"));

    unsafe { tb_snapshot_free(snap) };
}

#[test]
fn reports_errors_with_hints() {
    let f = Fixture::new("errors");
    unsafe { tb_world_set_text(f.w, s("main.typ"), s("#let x = 1\n#x.foo\n#match 3 { 1 => [a] }")) };
    let snap = unsafe { tb_world_compile(f.w) };
    let diags: Vec<TbDiagnostic> =
        (0..unsafe { tb_snapshot_diagnostic_count(snap) }).map(|i| unsafe { tb_snapshot_diagnostic(snap, i) }).collect();
    for d in &diags {
        println!("{} {}..{} {:?} hints {:?}", d.severity, d.utf16_start, d.utf16_end, text(d.message), text(d.hints));
    }
    assert!(diags.iter().any(|d| d.severity == 0 && d.origin == 1 && text(d.path) == "main.typ"), "a project error");
    unsafe { tb_snapshot_free(snap) };
}

#[test]
fn completes_fork_syntax() {
    let f = Fixture::new("complete");
    let hash = f.completions("c.typ", "#");
    let labels: Vec<&str> = hash.iter().map(|(_, l)| l.as_str()).collect();
    assert!(labels.contains(&"match expression"), "match snippet: {labels:?}");
    assert!(labels.contains(&"revoke rule"), "revoke snippet");

    // Field completion traces the value through a compile of the main file.
    let fields = f.completions("main.typ", "#type point(x, y) { let norm(p) = p.x }\n#point(1, 2).");
    let labels: Vec<&str> = fields.iter().map(|(_, l)| l.as_str()).collect();
    println!("custom type fields: {labels:?}");
    assert!(["x", "y", "norm"].iter().all(|l| labels.contains(l)), "custom type fields: {labels:?}");

    let calc = f.completions("main.typ", "#calc.");
    assert!(calc.iter().any(|(_, l)| l == "max"), "calc functions: {calc:?}");

    // An argument that takes any value offers the variables in scope.
    let any = f.completions("main.typ", "#let people = (1, 2)\n#repr(pe");
    assert!(any.iter().any(|(_, l)| l == "people"), "variables in an any argument: {any:?}");

    // A field accessor offers the fields of the collection's elements.
    let fields = f.completions("main.typ", "#let people = ((name: \"a\", age: 1),)\n#repr(people.map(.");
    let labels: Vec<&str> = fields.iter().map(|(_, l)| l.as_str()).collect();
    assert!(labels.contains(&"name") && labels.contains(&"age"), "accessor fields: {labels:?}");
}

#[test]
fn resolves_std_definitions() {
    let f = Fixture::new("definition");
    let (kind, name, url) = f.definition("d.typ", "#calc.max(1, 2)", "#calc.ma".len());
    assert_eq!((kind, name.as_str(), url.as_str()), (2, "max", "https://typst.app/docs/reference/foundations/calc/#functions-max"));
    let (kind, name, url) = f.definition("d.typ", "#pdf.attach(\"a.txt\")", "#pdf.atta".len());
    // As with Typst 0.15: the docs search stops at `math`, a module without a category, before reaching `pdf`.
    assert_eq!((kind, name.as_str(), url.as_str()), (2, "attach", ""));
    let (kind, name, _) = f.definition("d.typ", "#text(red)[x]", "#te".len());
    assert_eq!((kind, name.as_str()), (2, "text"));
    assert!(tb_symbol_count() > 1000, "symbol list");
}

#[test]
fn highlights_fork_keywords() {
    let src = "#match 2 { 1 => [a], _ => [b] }\n#type point(x, y)\n#revoke strong\n";
    let syn = unsafe { tb_syntax_new(s(src)) };
    let mut spans = vec![TbSpan { start: 0, end: 0, tag: 0 }; 64];
    let n = unsafe { tb_syntax_highlight(syn, 0, src.len() as u32, spans.as_mut_ptr(), spans.len()) };
    let keywords: Vec<&str> =
        spans[..n].iter().filter(|s| s.tag == 15).map(|s| &src[s.start as usize..s.end as usize]).collect();
    println!("keywords: {keywords:?}");
    for k in ["match", "type", "revoke"] {
        assert!(keywords.contains(&k), "{k} is a keyword: {keywords:?}");
    }
    unsafe { tb_syntax_free(syn) };
}

#[test]
fn formats_fork_syntax() {
    let src = "#match   2 {1=>[a],_=>[b]}\n#type point(x,y)\n#revoke   strong\n";
    let out = take(unsafe { tb_format(s(src), 0, 0, true, 80, 2) });
    let json: serde_json::Value = serde_json::from_slice(&out).expect("format JSON");
    let formatted = json["text"].as_str().unwrap();
    println!("{formatted}");
    assert!(formatted.contains("match 2") && formatted.contains("type point(x, y)") && formatted.contains("revoke strong"));
    assert!(detached_source(formatted).root().errors_and_warnings().0.is_empty(), "formatted text parses");
}


fn export(w: *mut TbWorld, f: unsafe extern "C" fn(*mut TbWorld, *mut bool) -> TbBytes) -> (bool, Vec<u8>) {
    let mut ok = false;
    let bytes = take(unsafe { f(w, &mut ok) });
    (ok, bytes)
}

#[test]
fn exports_docx_and_markdown() {
    use std::io::Read as _;
    let f = Fixture::new("semantic");
    unsafe { tb_snapshot_free(f.compile()) };

    let (ok, docx) = export(f.w, tb_world_export_docx);
    assert!(ok, "DOCX: {}", String::from_utf8_lossy(&docx));
    std::fs::write(f.out.join("fork.docx"), &docx).unwrap();
    let mut zip = zip::ZipArchive::new(std::io::Cursor::new(&docx)).expect("DOCX is a ZIP");
    let mut xml = String::new();
    zip.by_name("word/document.xml").expect("word/document.xml").read_to_string(&mut xml).unwrap();
    for text in ["Fork syntax", "one", "other", "plain", "Normal Typst", "strong"] {
        assert!(xml.contains(text), "{text:?} in word/document.xml");
    }
    assert!(xml.contains("oMath"), "the equation becomes Office Math");

    let (ok, md) = export(f.w, tb_world_export_markdown);
    let md = String::from_utf8(md).unwrap();
    assert!(ok, "Markdown: {md}");
    std::fs::write(f.out.join("fork.md"), &md).unwrap();
    println!("{md}");
    for text in ["# Fork syntax", "one, other, b", "Point 1 and 2.", "# Normal Typst", "**strong**", "[link](https://typst.app)"] {
        assert!(md.contains(text), "{text:?} in the Markdown");
    }
}

#[test]
fn reports_export_errors_with_their_place() {
    let f = Fixture::new("semantic-error");
    unsafe { tb_world_set_text(f.w, s("main.typ"), s("= Title\n#let x = 1\n#x.foo")) };
    for (name, export_fn) in [("docx", tb_world_export_docx as unsafe extern "C" fn(*mut TbWorld, *mut bool) -> TbBytes), ("md", tb_world_export_markdown)] {
        let (ok, bytes) = export(f.w, export_fn);
        let message = String::from_utf8(bytes).unwrap();
        println!("{name}: {message}");
        assert!(!ok, "{name} fails");
        assert!(message.starts_with("main.typ:3: "), "{name} error names its place: {message}");
    }
}

#[test]
fn unused_bindings_and_imports() {
    let unused = |text: &str, main: bool| -> Vec<String> {
        let json: Vec<serde_json::Value> = serde_json::from_slice(&take(unsafe { tb_lint_unused(s(text), main) })).unwrap();
        json.iter().map(|u| text.encode_utf16().collect::<Vec<_>>()[u["start"].as_u64().unwrap() as usize..u["end"].as_u64().unwrap() as usize].iter().map(|&c| char::from_u32(c as u32).unwrap()).collect()).collect()
    };
    assert_eq!(unused("#let x = 1\n#let y = 2\n#y", true), ["x"]);
    assert_eq!(unused("#let x = 1", false), Vec::<String>::new());       // another file may import it
    assert_eq!(unused("#{ let ä = 1 }\n#let _z = 1", false), ["ä"]);
    assert_eq!(unused("#import \"a.typ\": b, c\n#c", true), ["b"]);
}
