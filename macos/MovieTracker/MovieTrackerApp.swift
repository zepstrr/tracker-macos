import SwiftUI
import AppKit

@main
struct MovieTrackerApp: App {
    @StateObject private var library = MovieLibrary()
    var body: some Scene {
        WindowGroup {
            LibraryView().environmentObject(library).frame(minWidth: 900, minHeight: 640)
        }.commands {
            CommandGroup(replacing: .newItem) {}
            CommandMenu("Library") {
                Button("Add Title…") { NotificationCenter.default.post(name: .addTitle, object: nil) }.keyboardShortcut("n")
                Button("Import JSON…") { library.importJSON() }
                Button("Export JSON…") { library.exportJSON() }
            }
        }
    }
}

extension Notification.Name { static let addTitle = Notification.Name("addTitle"); static let addBook = Notification.Name("addBook") }

struct Movie: Identifiable, Codable {
    var id: String
    var title: String
    var type: String
    var status: String
    var year: Int?
    var posterUrl: String?
    var notes: String?
    var rating: Double?
    var watchedDate: String?
    var episodesWatched: Int?
    var totalEpisodes: Int?
    var currentSeason: Int?
    var seasonProgress: [String: SeasonProgress]?
    var externalId: String?
    var provider: String?
    var createdAt: String?
    var updatedAt: String?
    var extra: [String: JSONValue] = [:]

    init(id: String, title: String, type: String, status: String, year: Int?, posterUrl: String?, notes: String?, rating: Double?, watchedDate: String?, episodesWatched: Int?, totalEpisodes: Int?, currentSeason: Int?, seasonProgress: [String: SeasonProgress]?, externalId: String?, provider: String?, createdAt: String?, updatedAt: String?) {
        self.id=id; self.title=title; self.type=type; self.status=status; self.year=year; self.posterUrl=posterUrl; self.notes=notes; self.rating=rating; self.watchedDate=watchedDate; self.episodesWatched=episodesWatched; self.totalEpisodes=totalEpisodes; self.currentSeason=currentSeason; self.seasonProgress=seasonProgress; self.externalId=externalId; self.provider=provider; self.createdAt=createdAt; self.updatedAt=updatedAt
    }

    enum CodingKeys: String, CodingKey, CaseIterable { case id,title,type,status,year,posterUrl,notes,rating,watchedDate,episodesWatched,totalEpisodes,currentSeason,seasonProgress,externalId,provider,createdAt,updatedAt }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id); title = try c.decode(String.self, forKey: .title)
        type = try c.decode(String.self, forKey: .type); status = try c.decode(String.self, forKey: .status)
        year = try c.decodeIfPresent(Int.self, forKey: .year); posterUrl = try c.decodeIfPresent(String.self, forKey: .posterUrl)
        notes = try c.decodeIfPresent(String.self, forKey: .notes); rating = try c.decodeIfPresent(Double.self, forKey: .rating)
        watchedDate = try c.decodeIfPresent(String.self, forKey: .watchedDate); episodesWatched = try c.decodeIfPresent(Int.self, forKey: .episodesWatched)
        totalEpisodes = try c.decodeIfPresent(Int.self, forKey: .totalEpisodes); currentSeason = try c.decodeIfPresent(Int.self, forKey: .currentSeason)
        seasonProgress = try c.decodeIfPresent([String:SeasonProgress].self, forKey: .seasonProgress); externalId = try c.decodeIfPresent(String.self, forKey: .externalId)
        provider = try c.decodeIfPresent(String.self, forKey: .provider); createdAt = try c.decodeIfPresent(String.self, forKey: .createdAt); updatedAt = try c.decodeIfPresent(String.self, forKey: .updatedAt)
        let dynamic = try decoder.container(keyedBy: AnyCodingKey.self)
        let known = Set(CodingKeys.allCases.map(\.rawValue))
        extra = [:]
        for key in dynamic.allKeys where !known.contains(key.stringValue) { extra[key.stringValue] = try dynamic.decode(JSONValue.self, forKey: key) }
    }
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id,forKey:.id); try c.encode(title,forKey:.title); try c.encode(type,forKey:.type); try c.encode(status,forKey:.status)
        try c.encodeIfPresent(year,forKey:.year); try c.encodeIfPresent(posterUrl,forKey:.posterUrl); try c.encodeIfPresent(notes,forKey:.notes)
        try c.encodeIfPresent(rating,forKey:.rating); try c.encodeIfPresent(watchedDate,forKey:.watchedDate); try c.encodeIfPresent(episodesWatched,forKey:.episodesWatched)
        try c.encodeIfPresent(totalEpisodes,forKey:.totalEpisodes); try c.encodeIfPresent(currentSeason,forKey:.currentSeason); try c.encodeIfPresent(seasonProgress,forKey:.seasonProgress)
        try c.encodeIfPresent(externalId,forKey:.externalId); try c.encodeIfPresent(provider,forKey:.provider); try c.encodeIfPresent(createdAt,forKey:.createdAt); try c.encodeIfPresent(updatedAt,forKey:.updatedAt)
        var dynamic = encoder.container(keyedBy: AnyCodingKey.self)
        for (key, value) in extra { try dynamic.encode(value, forKey: AnyCodingKey(key)) }
    }
}
struct AnyCodingKey: CodingKey { var stringValue:String; var intValue:Int?=nil; init(_ value:String){stringValue=value}; init?(stringValue:String){self.stringValue=stringValue}; init?(intValue:Int){self.stringValue=String(intValue);self.intValue=intValue} }
struct SeasonProgress: Codable, Hashable { var episodesWatched: Int?; var totalEpisodes: Int? }
enum JSONValue: Codable { case string(String), number(Double), bool(Bool), object([String:JSONValue]), array([JSONValue]), null
    init(from d: Decoder) throws { let c = try d.singleValueContainer(); if c.decodeNil(){self = .null} else if let v=try? c.decode(Bool.self){self = .bool(v)} else if let v=try? c.decode(Double.self){self = .number(v)} else if let v=try? c.decode(String.self){self = .string(v)} else if let v=try? c.decode([String:JSONValue].self){self = .object(v)} else {self = .array(try c.decode([JSONValue].self))} }
    func encode(to e: Encoder) throws { var c=e.singleValueContainer(); switch self {case .string(let x):try c.encode(x);case .number(let x):try c.encode(x);case .bool(let x):try c.encode(x);case .object(let x):try c.encode(x);case .array(let x):try c.encode(x);case .null:try c.encodeNil()} }
}
