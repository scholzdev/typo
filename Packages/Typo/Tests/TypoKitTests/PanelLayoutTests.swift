import Testing
@testable import TypoKit

@Suite struct PanelLayoutTests {
    let all: Set<Panel> = [.navigator, .preview, .inspector]

    @Test func everythingFitsInAWideWindow() {
        #expect(PanelLayout.visible(windowWidth: 1400, wanted: all) == all)
        #expect(PanelLayout.requiredWidth(all) == 1400)
    }

    @Test func theInspectorGoesFirstThenTheNavigatorThenThePreview() {
        #expect(PanelLayout.visible(windowWidth: 1399, wanted: all) == [.navigator, .preview])
        #expect(PanelLayout.visible(windowWidth: 1119, wanted: all) == [.preview])
        #expect(PanelLayout.visible(windowWidth: 819, wanted: all) == [])
    }

    @Test func theLastOpenedPanelStays() {
        #expect(PanelLayout.visible(windowWidth: 1119, wanted: all, priority: .inspector) == [.inspector, .preview])
        #expect(PanelLayout.visible(windowWidth: 800, wanted: all, priority: .navigator) == [.navigator])
    }

    @Test func aNarrowerPanelDoesNotStayWhenOneBeforeItWent() {
        // Room for the inspector (280) but not the navigator (300): neither shows.
        #expect(PanelLayout.visible(windowWidth: 1110, wanted: all) == [.preview])
    }

    @Test func onlyWantedPanelsCount() {
        #expect(PanelLayout.visible(windowWidth: 900, wanted: [.inspector]) == [.inspector])
        #expect(PanelLayout.visible(windowWidth: 1100, wanted: [.navigator, .inspector], editor: PanelLayout.editorWidth(split: true)) == [.navigator])
    }
}
