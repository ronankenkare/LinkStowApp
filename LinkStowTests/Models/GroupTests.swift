import XCTest
import SwiftData
import SwiftUI
import ViewInspector
@testable import LinkStow

final class GroupTests: XCTestCase {
    var modelContainer: ModelContainer!
    var modelContext: ModelContext!
    
    // Constants from MainView.swift
    let DEVICE_CORNER_RADIUS: CGFloat = 38
    let PADDING: CGFloat = 16
    let GROUP_CORNER_RADIUS: CGFloat = 22 // DEVICE_CORNER_RADIUS - PADDING = 38 - 16
    let GROUP_HEIGHT: CGFloat = 44 // GROUP_CORNER_RADIUS * 2 = 22 * 2
    let GROUP_PADDING: CGFloat = 12
    let GROUP_STROKE_WIDTH: CGFloat = 4 // GROUP_PADDING / 3 = 12 / 3
    let GROUP_BUBBLE_SPACING: CGFloat = 8 // GROUP_PADDING - GROUP_STROKE_WIDTH = 12 - 4
    
    override func setUp() {
        super.setUp()
        
        // Create an in-memory ModelContainer for testing
        let schema = Schema([
            LinkModel.self,
            GroupModel.self
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        
        do {
            modelContainer = try ModelContainer(for: schema, configurations: [config])
            modelContext = ModelContext(modelContainer)
        } catch {
            XCTFail("Failed to create ModelContainer: \(error)")
        }
    }
    
    override func tearDown() {
        modelContext = nil
        modelContainer = nil
        super.tearDown()
    }
    
    // MARK: - Helper Methods
    
    /// Extract color components for comparison
    private func colorComponents(color: Color) -> (red: Double, green: Double, blue: Double, alpha: Double)? {
        let uiColor = UIColor(color)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        
        if uiColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha) {
            return (Double(red), Double(green), Double(blue), Double(alpha))
        } else {
            return nil
        }
    }
    
    /// Create a test GroupModel instance with various configurations
    func createTestGroup(
        name: String = "",
        icon: String = "link",
        emoji: String = "🔗",
        color: Color = Color.blue,
        type: SymbolType = .icon
    ) -> GroupModel {
        let group = GroupModel(
            name: name,
            icon: icon,
            emoji: emoji,
            color: color,
            type: type
        )
        modelContext.insert(group)
        try? modelContext.save()
        return group
    }
    
    /// Create a test LinkModel instance for relationship tests
    func createTestLink(
        url: String = "https://example.com",
        title: String = "Test Link",
        caption: String = "Test caption"
    ) -> LinkModel {
        let link = LinkModel(
            url: url,
            title: title,
            caption: caption,
            faviconImage: nil
        )
        modelContext.insert(link)
        try? modelContext.save()
        return link
    }
    
    // MARK: - Section 1: Initialization & Defaults Tests
    
    func testTC_GINIT_01_DefaultInitialization() throws {
        // TC-GINIT-01: Default initialization
        let group = GroupModel()
        modelContext.insert(group)
        try modelContext.save()
        
        // Verify name == ""
        XCTAssertEqual(group.name, "", "Default name should be empty string")
        
        // Verify symbol.type == .icon
        XCTAssertEqual(group.symbol.getSymbolType(), .icon, "Default symbol type should be .icon")
        
        // Verify symbol.icon == "link"
        XCTAssertEqual(group.symbol.icon, "link", "Default icon should be 'link'")
        
        // Verify symbol.emoji == "🔗"
        XCTAssertEqual(group.symbol.emoji, "🔗", "Default emoji should be '🔗'")
        
        // Verify symbol.color == .blue (using colorComponents)
        let defaultColor = group.symbol.getColor()
        let blueColor = Color.blue
        let defaultComponents = colorComponents(color: defaultColor)
        let blueComponents = colorComponents(color: blueColor)
        guard let defaultComps = defaultComponents, let blueComps = blueComponents else {
            XCTFail("Failed to extract color components")
            return
        }
        XCTAssertEqual(defaultComps.red, blueComps.red, accuracy: 0.01, "Default color red component should match blue")
        XCTAssertEqual(defaultComps.green, blueComps.green, accuracy: 0.01, "Default color green component should match blue")
        XCTAssertEqual(defaultComps.blue, blueComps.blue, accuracy: 0.01, "Default color blue component should match blue")
        
        // Verify links.isEmpty == true
        XCTAssertTrue(group.links.isEmpty, "Default links should be empty")
        
        // Verify symbol.faviconData == nil
        XCTAssertNil(group.symbol.faviconData, "Default faviconData should be nil")
    }
    
    func testTC_GINIT_02_CustomInitialization() throws {
        // TC-GINIT-02: Custom initialization
        let customName = "My Custom Group"
        let customIcon = "star.fill"
        let customEmoji = "⭐"
        let customColor = Color.red
        let customType = SymbolType.icon
        
        let group = createTestGroup(
            name: customName,
            icon: customIcon,
            emoji: customEmoji,
            color: customColor,
            type: customType
        )
        
        // Verify all values persist correctly
        XCTAssertEqual(group.name, customName, "Name should be set correctly")
        XCTAssertEqual(group.symbol.icon, customIcon, "Icon should be set correctly")
        XCTAssertEqual(group.symbol.emoji, customEmoji, "Emoji should be set correctly")
        XCTAssertEqual(group.symbol.getSymbolType(), customType, "Symbol type should be set correctly")
        
        // Verify color
        let groupColor = group.symbol.getColor()
        let redColor = customColor
        let groupComponents = colorComponents(color: groupColor)
        let redComponents = colorComponents(color: redColor)
        guard let groupComps = groupComponents, let redComps = redComponents else {
            XCTFail("Failed to extract color components")
            return
        }
        XCTAssertEqual(groupComps.red, redComps.red, accuracy: 0.01, "Color red component should match")
        XCTAssertEqual(groupComps.green, redComps.green, accuracy: 0.01, "Color green component should match")
        XCTAssertEqual(groupComps.blue, redComps.blue, accuracy: 0.01, "Color blue component should match")
        
        // Verify faviconData == nil always
        XCTAssertNil(group.symbol.faviconData, "faviconData should always be nil for groups")
    }
    
    func testTC_GINIT_03_SymbolTypeEmoji() throws {
        // TC-GINIT-03: Symbol type .emoji
        let group = createTestGroup(
            name: "Emoji Group",
            icon: "link",
            emoji: "⭐",
            color: .green,
            type: .emoji
        )
        
        // Verify symbol.type == .emoji
        XCTAssertEqual(group.symbol.getSymbolType(), .emoji, "Symbol type should be .emoji")
        
        // Verify emoji value is set correctly
        XCTAssertEqual(group.symbol.emoji, "⭐", "Emoji should be set correctly")
    }
    
    func testTC_GINIT_04_SymbolTypeFavicon() throws {
        // TC-GINIT-04: Symbol type .favicon
        let group = createTestGroup(
            name: "Favicon Group",
            icon: "link",
            emoji: "🔗",
            color: .blue,
            type: .favicon
        )
        
        // Verify faviconData == nil (groups don't use favicons)
        XCTAssertNil(group.symbol.faviconData, "faviconData should be nil for groups even with .favicon type")
        
        // Verify type is set correctly
        XCTAssertEqual(group.symbol.getSymbolType(), .favicon, "Symbol type should be .favicon")
    }
    
    // MARK: - Section 2: updateGroup() Logic Tests
    
    func testTC_GUPD_01_NameUpdate() throws {
        // TC-GUPD-01: Name update
        let group = createTestGroup(name: "Original Name")
        
        group.updateGroup(
            name: "Updated Name",
            icon: group.symbol.icon,
            emoji: group.symbol.emoji,
            color: group.symbol.getColor(),
            type: group.symbol.getSymbolType()
        )
        
        try modelContext.save()
        
        // Verify name replaced correctly
        XCTAssertEqual(group.name, "Updated Name", "Name should be updated correctly")
    }
    
    func testTC_GUPD_02_SymbolUpdateToIcon() throws {
        // TC-GUPD-02: Symbol update to .icon
        let group = createTestGroup(
            name: "Test Group",
            icon: "link",
            emoji: "🔗",
            color: .blue,
            type: .emoji
        )
        
        // Update symbol to .icon
        group.updateGroup(
            name: group.name,
            icon: "star.fill",
            emoji: "⭐",
            color: .red,
            type: .icon
        )
        
        try modelContext.save()
        
        // Verify old symbol replaced
        XCTAssertEqual(group.symbol.getSymbolType(), .icon, "Symbol type should be .icon")
        XCTAssertEqual(group.symbol.icon, "star.fill", "Icon should be updated")
        
        // Verify color updated
        let updatedColor = group.symbol.getColor()
        let redColor = Color.red
        let updatedComponents = colorComponents(color: updatedColor)
        let redComponents = colorComponents(color: redColor)
        guard let updatedComps = updatedComponents, let redComps = redComponents else {
            XCTFail("Failed to extract color components")
            return
        }
        XCTAssertEqual(updatedComps.red, redComps.red, accuracy: 0.01, "Color should be updated to red")
    }
    
    func testTC_GUPD_03_SymbolUpdateToEmoji() throws {
        // TC-GUPD-03: Symbol update to .emoji
        let group = createTestGroup(
            name: "Test Group",
            icon: "link",
            emoji: "🔗",
            color: .blue,
            type: .icon
        )
        
        // Update symbol to .emoji
        group.updateGroup(
            name: group.name,
            icon: "star.fill",
            emoji: "⭐",
            color: .green,
            type: .emoji
        )
        
        try modelContext.save()
        
        // Verify emoji replaces icon usage
        XCTAssertEqual(group.symbol.getSymbolType(), .emoji, "Symbol type should be .emoji")
        XCTAssertEqual(group.symbol.emoji, "⭐", "Emoji should be updated")
    }
    
    func testTC_GUPD_04_MultipleSymbolUpdates() throws {
        // TC-GUPD-04: Multiple symbol updates
        let group = createTestGroup(
            name: "Test Group",
            icon: "link",
            emoji: "🔗",
            color: .blue,
            type: .icon
        )
        
        // First update to emoji
        group.updateGroup(
            name: group.name,
            icon: "star.fill",
            emoji: "⭐",
            color: .red,
            type: .emoji
        )
        
        // Second update back to icon
        group.updateGroup(
            name: group.name,
            icon: "heart.fill",
            emoji: "❤️",
            color: .pink,
            type: .icon
        )
        
        // Third update to emoji again
        group.updateGroup(
            name: group.name,
            icon: "bookmark.fill",
            emoji: "📚",
            color: .green,
            type: .emoji
        )
        
        try modelContext.save()
        
        // Verify no stale data retained
        XCTAssertEqual(group.symbol.getSymbolType(), .emoji, "Final symbol type should be .emoji")
        XCTAssertEqual(group.symbol.emoji, "📚", "Final emoji should be correct")
        XCTAssertEqual(group.symbol.icon, "bookmark.fill", "Icon should be updated (even though not used)")
        
        // Verify final state is correct
        let finalColor = group.symbol.getColor()
        let greenColor = Color.green
        let finalComponents = colorComponents(color: finalColor)
        let greenComponents = colorComponents(color: greenColor)
        guard let finalComps = finalComponents, let greenComps = greenComponents else {
            XCTFail("Failed to extract color components")
            return
        }
        XCTAssertEqual(finalComps.red, greenComps.red, accuracy: 0.01, "Final color should be green")
    }
    
    func testTC_GUPD_05_LinksArrayUnchanged() throws {
        // TC-GUPD-05: Links array unchanged
        let group = createTestGroup(name: "Test Group")
        let link1 = createTestLink(url: "https://example1.com")
        let link2 = createTestLink(url: "https://example2.com")
        
        // Add groups to links (which adds links to group via inverse relationship)
        link1.updateLink(
            title: link1.title,
            caption: link1.caption,
            symbolType: .icon,
            symbolIcon: "link",
            symbolEmoji: "🔗",
            symbolColor: .blue,
            reminderEnabled: false,
            reminderDate: Date(),
            reminderAllDay: false,
            groups: [group],
            isHidden: false
        )
        
        link2.updateLink(
            title: link2.title,
            caption: link2.caption,
            symbolType: .icon,
            symbolIcon: "link",
            symbolEmoji: "🔗",
            symbolColor: .blue,
            reminderEnabled: false,
            reminderDate: Date(),
            reminderAllDay: false,
            groups: [group],
            isHidden: false
        )
        
        try modelContext.save()
        
        // Verify group has links
        XCTAssertEqual(group.links.count, 2, "Group should have 2 links before update")
        
        // Update group
        group.updateGroup(
            name: "Updated Name",
            icon: "star.fill",
            emoji: "⭐",
            color: .red,
            type: .icon
        )
        
        try modelContext.save()
        
        // Verify links array unchanged
        XCTAssertEqual(group.links.count, 2, "Links array should be unchanged after update")
    }
    
    func testTC_GUPD_06_FaviconDataAlwaysNil() throws {
        // TC-GUPD-06: faviconData always nil
        let group = createTestGroup(name: "Test Group")
        
        // Verify initial state
        XCTAssertNil(group.symbol.faviconData, "faviconData should be nil initially")
        
        // Update group multiple times
        group.updateGroup(
            name: "Updated 1",
            icon: "star.fill",
            emoji: "⭐",
            color: .red,
            type: .icon
        )
        XCTAssertNil(group.symbol.faviconData, "faviconData should be nil after first update")
        
        group.updateGroup(
            name: "Updated 2",
            icon: "heart.fill",
            emoji: "❤️",
            color: .pink,
            type: .emoji
        )
        XCTAssertNil(group.symbol.faviconData, "faviconData should be nil after second update")
        
        group.updateGroup(
            name: "Updated 3",
            icon: "bookmark.fill",
            emoji: "📚",
            color: .green,
            type: .favicon
        )
        XCTAssertNil(group.symbol.faviconData, "faviconData should be nil after third update (even with .favicon type)")
        
        try modelContext.save()
    }
    
    // MARK: - Section 3: Relationship Behavior (SwiftData) Tests
    
    func testTC_GREL_01_AddGroupToLinkModelGroups() throws {
        // TC-GREL-01: Add group to LinkModel.groups
        let group = createTestGroup(name: "Test Group")
        let link = createTestLink()
        
        // Fetch group to ensure we're using a managed object
        let fetchDescriptor = FetchDescriptor<GroupModel>(predicate: #Predicate { $0.name == "Test Group" })
        let fetchedGroups = try modelContext.fetch(fetchDescriptor)
        guard let managedGroup = fetchedGroups.first else {
            XCTFail("Should be able to fetch the group")
            return
        }
        
        // Add group to link via updateLink(groups:)
        link.updateLink(
            title: link.title,
            caption: link.caption,
            symbolType: .icon,
            symbolIcon: "link",
            symbolEmoji: "🔗",
            symbolColor: .blue,
            reminderEnabled: false,
            reminderDate: Date(),
            reminderAllDay: false,
            groups: [managedGroup],
            isHidden: false
        )
        
        try modelContext.save()
        
        // Verify group appears in link.groups
        XCTAssertEqual(link.groups.count, 1, "Link should have 1 group")
        XCTAssertTrue(link.groups.contains(where: { $0 === managedGroup }), "Link should contain the group")
        
        // Verify link appears in group.links (inverse relationship)
        XCTAssertEqual(managedGroup.links.count, 1, "Group should have 1 link")
        XCTAssertTrue(managedGroup.links.contains(where: { $0 === link }), "Group should contain the link")
    }
    
    func testTC_GREL_02_RemoveGroupFromLink() throws {
        // TC-GREL-02: Remove group from link
        let group = createTestGroup(name: "Test Group")
        let link = createTestLink()
        
        // Fetch group to ensure we're using a managed object
        let fetchDescriptor = FetchDescriptor<GroupModel>(predicate: #Predicate { $0.name == "Test Group" })
        let fetchedGroups = try modelContext.fetch(fetchDescriptor)
        guard let managedGroup = fetchedGroups.first else {
            XCTFail("Should be able to fetch the group")
            return
        }
        
        // Create relationship
        link.updateLink(
            title: link.title,
            caption: link.caption,
            symbolType: .icon,
            symbolIcon: "link",
            symbolEmoji: "🔗",
            symbolColor: .blue,
            reminderEnabled: false,
            reminderDate: Date(),
            reminderAllDay: false,
            groups: [managedGroup],
            isHidden: false
        )
        
        try modelContext.save()
        
        // Verify relationship exists
        XCTAssertEqual(link.groups.count, 1, "Link should have 1 group before removal")
        XCTAssertEqual(managedGroup.links.count, 1, "Group should have 1 link before removal")
        
        // Remove group from link
        link.updateLink(
            title: link.title,
            caption: link.caption,
            symbolType: .icon,
            symbolIcon: "link",
            symbolEmoji: "🔗",
            symbolColor: .blue,
            reminderEnabled: false,
            reminderDate: Date(),
            reminderAllDay: false,
            groups: [],
            isHidden: false
        )
        
        try modelContext.save()
        
        // Verify relationship removed on both sides
        XCTAssertEqual(link.groups.count, 0, "Link should have 0 groups after removal")
        XCTAssertEqual(managedGroup.links.count, 0, "Group should have 0 links after removal")
    }
    
    func testTC_GREL_03_MultipleLinksWithSameGroup() throws {
        // TC-GREL-03: Multiple links with same group
        let group = createTestGroup(name: "Shared Group")
        let link1 = createTestLink(url: "https://example1.com")
        let link2 = createTestLink(url: "https://example2.com")
        let link3 = createTestLink(url: "https://example3.com")
        
        // Fetch group to ensure we're using a managed object
        let fetchDescriptor = FetchDescriptor<GroupModel>(predicate: #Predicate { $0.name == "Shared Group" })
        let fetchedGroups = try modelContext.fetch(fetchDescriptor)
        guard let managedGroup = fetchedGroups.first else {
            XCTFail("Should be able to fetch the group")
            return
        }
        
        // Add same group to all links
        for link in [link1, link2, link3] {
            link.updateLink(
                title: link.title,
                caption: link.caption,
                symbolType: .icon,
                symbolIcon: "link",
                symbolEmoji: "🔗",
                symbolColor: .blue,
                reminderEnabled: false,
                reminderDate: Date(),
                reminderAllDay: false,
                groups: [managedGroup],
                isHidden: false
            )
        }
        
        try modelContext.save()
        
        // Verify group.links.count matches
        XCTAssertEqual(managedGroup.links.count, 3, "Group should have 3 links")
        
        // Verify no duplication
        XCTAssertEqual(link1.groups.count, 1, "Link1 should have 1 group")
        XCTAssertEqual(link2.groups.count, 1, "Link2 should have 1 group")
        XCTAssertEqual(link3.groups.count, 1, "Link3 should have 1 group")
        
        // Verify all links reference the same group instance
        XCTAssertTrue(link1.groups.first === managedGroup, "Link1 should reference the same group")
        XCTAssertTrue(link2.groups.first === managedGroup, "Link2 should reference the same group")
        XCTAssertTrue(link3.groups.first === managedGroup, "Link3 should reference the same group")
    }
    
    func testTC_GREL_04_IdentitySemantics() throws {
        // TC-GREL-04: Identity semantics
        // Create two different GroupModel instances with same values
        let group1 = createTestGroup(
            name: "Same Name",
            icon: "star.fill",
            emoji: "⭐",
            color: .blue,
            type: .icon
        )
        
        let group2 = createTestGroup(
            name: "Same Name",
            icon: "star.fill",
            emoji: "⭐",
            color: .blue,
            type: .icon
        )
        
        // Verify they are treated as distinct (different persistentModelID)
        XCTAssertNotEqual(group1.persistentModelID, group2.persistentModelID, "Groups should have different persistentModelIDs")
        
        // Verify they can both exist independently
        let fetchDescriptor = FetchDescriptor<GroupModel>(predicate: #Predicate { $0.name == "Same Name" })
        let fetchedGroups = try modelContext.fetch(fetchDescriptor)
        XCTAssertEqual(fetchedGroups.count, 2, "Should have 2 groups with same name")
        
        // Verify they are different instances
        let fetchedGroup1 = fetchedGroups.first { $0.persistentModelID == group1.persistentModelID }
        let fetchedGroup2 = fetchedGroups.first { $0.persistentModelID == group2.persistentModelID }
        XCTAssertNotNil(fetchedGroup1, "Should be able to fetch group1")
        XCTAssertNotNil(fetchedGroup2, "Should be able to fetch group2")
        XCTAssertFalse(fetchedGroup1 === fetchedGroup2, "Groups should be different instances")
    }
    
    // MARK: - Section 4: getSymbolColor() Tests
    
    func testTC_GCOL_01_ReturnsCorrectColorForIconSymbol() throws {
        // TC-GCOL-01: Returns correct color for icon symbol
        let testColor = Color.red
        let group = createTestGroup(
            name: "Test Group",
            icon: "star.fill",
            emoji: "⭐",
            color: testColor,
            type: .icon
        )
        
        // Verify getSymbolColor() returns correct color
        let symbolColor = group.getSymbolColor()
        let expectedColor = testColor
        let symbolComponents = colorComponents(color: symbolColor)
        let expectedComponents = colorComponents(color: expectedColor)
        guard let symbolComps = symbolComponents, let expectedComps = expectedComponents else {
            XCTFail("Failed to extract color components")
            return
        }
        XCTAssertEqual(symbolComps.red, expectedComps.red, accuracy: 0.01, "Color red component should match")
        XCTAssertEqual(symbolComps.green, expectedComps.green, accuracy: 0.01, "Color green component should match")
        XCTAssertEqual(symbolComps.blue, expectedComps.blue, accuracy: 0.01, "Color blue component should match")
    }
    
    func testTC_GCOL_02_ReturnsCorrectColorForEmojiSymbol() throws {
        // TC-GCOL-02: Returns correct color for emoji symbol
        let testColor = Color.green
        let group = createTestGroup(
            name: "Test Group",
            icon: "star.fill",
            emoji: "⭐",
            color: testColor,
            type: .emoji
        )
        
        // Verify getSymbolColor() returns correct color
        let symbolColor = group.getSymbolColor()
        let expectedColor = testColor
        let symbolComponents = colorComponents(color: symbolColor)
        let expectedComponents = colorComponents(color: expectedColor)
        guard let symbolComps = symbolComponents, let expectedComps = expectedComponents else {
            XCTFail("Failed to extract color components")
            return
        }
        XCTAssertEqual(symbolComps.red, expectedComps.red, accuracy: 0.01, "Color red component should match")
        XCTAssertEqual(symbolComps.green, expectedComps.green, accuracy: 0.01, "Color green component should match")
        XCTAssertEqual(symbolComps.blue, expectedComps.blue, accuracy: 0.01, "Color blue component should match")
    }
    
    func testTC_GCOL_03_DoesNotCrashForUnexpectedSymbolType() throws {
        // TC-GCOL-03: Does not crash for unexpected symbol type
        // Test with all SymbolType cases
        for symbolType in SymbolType.allCases {
            let group = createTestGroup(
                name: "Test Group",
                icon: "link",
                emoji: "🔗",
                color: .blue,
                type: symbolType
            )
            
            // Verify no crashes
            let color = group.getSymbolColor()
            XCTAssertNotNil(color, "getSymbolColor should not return nil for \(symbolType)")
            
            // Verify color components can be extracted
            let components = colorComponents(color: color)
            XCTAssertNotNil(components, "Should be able to extract color components for \(symbolType)")
        }
    }
    
    // MARK: - Group bubble view tests

    @MainActor
    func testTC_GVIEW_01_IconRendering() throws {
        let group = createTestGroup(name: "Icon Group", icon: "star.fill", type: .icon)
        let image = try groupBubble(group: group, selected: false).inspect().find(ViewType.Image.self)
        XCTAssertEqual(try image.name(), "star.fill")
        XCTAssertEqual(try image.fixedWidth(), 16)
        XCTAssertEqual(try image.fixedHeight(), 16)
    }

    @MainActor
    func testTC_GVIEW_02_EmojiRendering() throws {
        let group = createTestGroup(name: "Emoji Group", emoji: "⭐", type: .emoji)
        let emoji = try groupBubble(group: group, selected: false).inspect().find(text: "⭐")
        XCTAssertTrue(try emoji.attributes().isBold())
        // Text.bold() has its own attribute; the base font is still 16 pt.
        XCTAssertEqual(try emoji.attributes().font(), .system(size: 16))
    }

    @MainActor
    func testTC_GVIEW_03_FallbackRendering() throws {
        let group = createTestGroup(name: "Favicon Group", type: .favicon)
        let image = try groupBubble(group: group, selected: false).inspect().find(ViewType.Image.self)
        XCTAssertEqual(try image.name(), "link")
    }

    @MainActor
    func testTC_GVIEW_04_GroupNameAppearsCorrectly() throws {
        let group = createTestGroup(name: "My Test Group")
        let name = try groupBubble(group: group, selected: false).inspect().find(text: group.name)
        XCTAssertTrue(try name.attributes().isBold())
    }

    @MainActor
    func testTC_GVIEW_05_EmptyGroupNameRendersWithoutCrash() throws {
        let group = createTestGroup(name: "")
        XCTAssertNoThrow(try groupBubble(group: group, selected: false).inspect().find(text: ""))
    }

    @MainActor
    func testTC_GVIEW_06_LongGroupNameUsesOneLine() throws {
        let name = String(repeating: "A", count: 100)
        let group = createTestGroup(name: name)
        let label = try groupBubble(group: group, selected: false).inspect().find(text: name)
        XCTAssertEqual(try label.lineLimit(), 1)
    }

    @MainActor
    func testTC_GVIEW_07_SelectedStateStyling() throws {
        let group = createTestGroup(name: "Selected", color: .red)
        let bubble = try groupBubble(group: group, selected: true).inspect().find(ViewType.HStack.self)
        XCTAssertEqual(try bubble.foregroundColor(), .white)
        XCTAssertEqual(try bubble.glassEffect().tintColor(), group.getSymbolColor().opacity(0.8))
    }

    @MainActor
    func testTC_GVIEW_08_UnselectedStateStyling() throws {
        let group = createTestGroup(name: "Unselected", color: .red)
        let bubble = try groupBubble(group: group, selected: false).inspect().find(ViewType.HStack.self)
        XCTAssertEqual(try bubble.foregroundColor(), Color("GroupForeground"))
        XCTAssertEqual(try bubble.glassEffect().tintColor(), Color("GroupBackground").opacity(0.8))
    }

    @MainActor
    func testTC_GVIEW_09_HeightEqualsGroupHeight() throws {
        let group = createTestGroup(name: "Height")
        let bubble = try groupBubble(group: group, selected: false).inspect().find(ViewType.HStack.self)
        XCTAssertEqual(try bubble.fixedHeight(), 44)
    }

    @MainActor
    func testTC_GVIEW_10_PaddingEqualsGroupPadding() throws {
        let group = createTestGroup(name: "Padding")
        let bubble = try groupBubble(group: group, selected: false).inspect().find(ViewType.HStack.self)
        let padding = try bubble.padding()
        XCTAssertEqual([padding.top, padding.leading, padding.bottom, padding.trailing], [12, 12, 12, 12])
    }

    @MainActor
    func testTC_GVIEW_11_CapsuleGlassIsInteractive() throws {
        let group = createTestGroup(name: "Capsule")
        let bubble = try groupBubble(group: group, selected: false).inspect().find(ViewType.HStack.self)
        let glass = try bubble.glassEffect()
        XCTAssertTrue(try glass.isInteractive())
        XCTAssertNoThrow(try glass.shape(Capsule.self))
        // Actual hit-testing on the capsule padding is tested by LinkCaptureUITests.
    }

    @MainActor
    func testTC_GEDGE_01_InvalidSFSymbolNameFallsBack() throws {
        let group = createTestGroup(name: "Invalid", icon: "invalid.symbol.name.that.does.not.exist", type: .icon)
        let image = try groupBubble(group: group, selected: false).inspect().find(ViewType.Image.self)
        XCTAssertEqual(try image.name(), "link")
    }

    @MainActor
    func testTC_GEDGE_02_MeasureBuildingManyGroupBubbles() {
        let groups = (0..<100).map { index in
            createTestGroup(name: "Group \(index)", type: index.isMultiple(of: 2) ? .icon : .emoji)
        }
        measure(metrics: [XCTClockMetric()]) {
            let names = groups.compactMap { group in
                try? groupBubble(group: group, selected: false).inspect().find(text: group.name).string()
            }
            XCTAssertEqual(names, groups.map(\.name))
        }
    }

    @MainActor
    func testTC_GEDGE_03_UpdatedGroupShowsLatestNameAndIcon() throws {
        let group = createTestGroup(name: "Before")
        try modelContext.save()
        let identity = group.persistentModelID

        for index in 0..<50 {
            group.updateGroup(name: "Updated \(index)", icon: "heart.fill", emoji: "❤️",
                              color: .red, type: index.isMultiple(of: 2) ? .icon : .emoji)
        }
        try modelContext.save()
        let view = try groupBubble(group: group, selected: false).inspect()
        XCTAssertEqual(group.persistentModelID, identity)
        XCTAssertEqual(try view.find(text: "Updated 49").string(), "Updated 49")
        XCTAssertEqual(try view.find(text: "❤️").string(), "❤️")
        XCTAssertThrowsError(try view.find(text: "Before"))
    }
}
