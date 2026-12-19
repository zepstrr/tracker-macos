import SwiftUI
import UniformTypeIdentifiers

private struct OMDbResponse: Decodable { var Search:[OMDbHit]? }
private struct OMDbHit: Decodable, Identifiable { var Title:String; var Year:String; var imdbID:String; var mediaType:String; var Poster:String; var id:String { imdbID }; enum CodingKeys:String,CodingKey { case Title,Year,imdbID,mediaType = "Type",Poster } }

@MainActor final class MovieLibrary: ObservableObject {
    @Published var movies:[Movie] = []
    @Published var books:[Book] = []
    @Published var error:String?
    @Published var query = ""
    @Published var status = "all"
    @Published var type = "all"
    @Published var sort = "added"
    private let file:URL
    init() { let dir=FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("Tracker",isDirectory:true); try? FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true); file=dir.appendingPathComponent("tracker.json"); load() }
    func load(){ guard FileManager.default.fileExists(atPath:file.path) else { movies=[];books=[]; return }; do { let data=try Data(contentsOf:file);let combined=try JSONDecoder().decode(TrackerData.self,from:data);movies=combined.movies;books=combined.books } catch { do { movies=try JSONDecoder().decode([Movie].self,from:Data(contentsOf:file));books=[] } catch { self.error="Could not read library: \(error.localizedDescription)" } } }
    func save(){ do { let data=try JSONEncoder().encode(TrackerData(movies:movies,books:books)); try data.write(to:file,options:.atomic) } catch { self.error="Could not save library: \(error.localizedDescription)" } }
    var filtered:[Movie] { var a=movies.filter{ (status == "all" || $0.status == status) && (type == "all" || $0.type == type) && (query.isEmpty || $0.title.localizedCaseInsensitiveContains(query) || ($0.notes ?? "").localizedCaseInsensitiveContains(query)) }; if sort == "title" {a.sort{$0.title.localizedCompare($1.title) == .orderedAscending}} else if sort == "year" {a.sort{($0.year ?? 0)>($1.year ?? 0)}} else if sort == "rating" {a.sort{($0.rating ?? 0)>($1.rating ?? 0)}} else {a.sort{($0.createdAt ?? "")>($1.createdAt ?? "")}}; return a }
    func importJSON(){ let p=NSOpenPanel(); p.allowedContentTypes=[.json]; p.begin{r in guard r == .OK,let u=p.url else{return}; do { let d=try Data(contentsOf:u);if let incoming=try? JSONDecoder().decode(TrackerData.self,from:d){self.movies += incoming.movies.filter{m in !self.movies.contains{$0.id == m.id}};self.books += incoming.books.filter{b in !self.books.contains{$0.id == b.id}}}else{let incoming=try JSONDecoder().decode([Movie].self,from:d);self.movies += incoming.filter{m in !self.movies.contains{$0.id == m.id}}};self.save() } catch {self.error="Import failed: \(error.localizedDescription)"} } }
    func exportJSON(){ let p=NSSavePanel(); p.allowedContentTypes=[.json]; p.nameFieldStringValue="tracker-export.json"; p.begin{r in guard r == .OK,let u=p.url else{return}; do { try JSONEncoder().encode(TrackerData(movies:self.movies,books:self.books)).write(to:u,options:.atomic) } catch {self.error="Export failed: \(error.localizedDescription)"} } }
    func offerMigrationIfNeeded(){ guard !FileManager.default.fileExists(atPath:file.path) else{return}; let old=FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("MovieTracker/movies.json");let source=FileManager.default.fileExists(atPath:old.path) ? old : (Bundle.main.url(forResource:"movies",withExtension:"json") ?? old);guard FileManager.default.fileExists(atPath:source.path) else{return};let a=NSAlert(); a.messageText="Import existing movie library?"; a.informativeText="Copies your existing movie data into Tracker. The original file stays unchanged."; a.addButton(withTitle:"Import Copy"); a.addButton(withTitle:"Later"); if a.runModal() == .alertFirstButtonReturn { do { movies=try JSONDecoder().decode([Movie].self,from:Data(contentsOf:source));books=[];save() } catch { self.error="Migration failed: \(error.localizedDescription)" } }
    }
}

struct TrackerData: Codable { var movies:[Movie];var books:[Book] }
struct Book: Identifiable, Codable { var id:String=UUID().uuidString;var title:String;var author:String="";var status:String="to-read";var notes:String="";var coverURL:String?=nil;var isbn:String?=nil }

struct LibraryView: View {
 @EnvironmentObject var lib:MovieLibrary; @State private var editor:Movie?; @State private var showEditor=false;@State private var showingBooks=false
 @AppStorage("movieTrackerDarkMode") private var darkMode = true
 private let columns=[GridItem(.adaptive(minimum:145,maximum:210),spacing:18)]
 var body: some View { ZStack { (darkMode ? Color.black : Color(red:0.94,green:0.94,blue:0.96)).ignoresSafeArea(); VStack(spacing:0){ HStack{ VStack(alignment:.leading,spacing:4){Text("TRACKER").font(.caption2.weight(.bold)).tracking(2).foregroundStyle(darkMode ? .white.opacity(0.55) : .black.opacity(0.5));Text(showingBooks ? "Your books" : "Your collection").font(.largeTitle.weight(.semibold)) }; Spacer(); Button { darkMode.toggle() } label:{Image(systemName:darkMode ? "sun.max" : "moon").padding(10).background(.ultraThinMaterial,in:Circle())}.buttonStyle(.plain).accessibilityLabel("Toggle appearance");Button{showingBooks.toggle()}label:{Label(showingBooks ? "Movies" : "Books",systemImage:showingBooks ? "film" : "book.closed").padding(.horizontal,16).padding(.vertical,10).background(.ultraThinMaterial,in:Capsule())}.buttonStyle(.plain);if showingBooks { Button { NotificationCenter.default.post(name:.addBook,object:nil) } label:{Label("Add Book",systemImage:"plus").padding(.horizontal,16).padding(.vertical,10).background(.ultraThinMaterial,in:Capsule())}.buttonStyle(.plain).keyboardShortcut("n") } else { Button { editor=nil;showEditor=true } label:{Label("Add Title",systemImage:"plus").padding(.horizontal,16).padding(.vertical,10).background(.ultraThinMaterial,in:Capsule())}.buttonStyle(.plain).keyboardShortcut("n") } }.padding(24)
 if showingBooks { BooksView().environmentObject(lib) } else {
 HStack(spacing:12){TextField("Search titles and notes",text:$lib.query).textFieldStyle(.plain).padding(10).background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:12)).frame(maxWidth:320);Picker("Status",selection:$lib.status){Text("All").tag("all");Text("Watched").tag("watched");Text("Watching").tag("watching");Text("To Watch").tag("to-watch")}.pickerStyle(.menu).frame(width:130);Picker("Type",selection:$lib.type){Text("All types").tag("all");ForEach(["movie","series","anime","animated-movie"],id:\.self){Text($0.capitalized).tag($0)}}.pickerStyle(.menu).frame(width:130);Picker("Sort",selection:$lib.sort){Text("Recently added").tag("added");Text("Title").tag("title");Text("Year").tag("year");Text("Rating").tag("rating")}.pickerStyle(.menu).frame(width:145);Spacer();Menu {Button("Import JSON…"){lib.importJSON()};Button("Export JSON…"){lib.exportJSON()}} label:{Image(systemName:"ellipsis.circle").font(.title2).padding(9).background(.ultraThinMaterial,in:Circle())}.menuStyle(.borderlessButton) }.padding(.horizontal,24).padding(.bottom,18)
 ScrollView { LazyVGrid(columns:columns,spacing:20){ForEach(lib.filtered){m in Button {editor=m;showEditor=true} label:{PosterCard(movie:m)}.buttonStyle(.plain).contextMenu{Button("Edit"){editor=m;showEditor=true};Button("Delete",role:.destructive){lib.movies.removeAll{$0.id == m.id};lib.save()}} }}.padding(24) }.scrollIndicators(.hidden)
 } }.foregroundStyle(darkMode ? .white : .black) }.preferredColorScheme(darkMode ? .dark : .light).onAppear { DispatchQueue.main.async { lib.offerMigrationIfNeeded() } }.sheet(isPresented:$showEditor){MovieEditor(movie:editor){saved in if let i=lib.movies.firstIndex(where:{$0.id == saved.id}){lib.movies[i]=saved}else{lib.movies.insert(saved,at:0)};lib.save()}.frame(width:520,height:660).presentationBackground(.ultraThinMaterial)}.alert("Library",isPresented:Binding(get:{lib.error != nil},set:{if !$0{lib.error=nil}})){Button("OK"){lib.error=nil}} message:{Text(lib.error ?? "")} }
}
struct PosterCard:View{let movie:Movie;var body:some View{VStack(alignment:.leading,spacing:8){AsyncImage(url:URL(string:movie.posterUrl ?? "")){image in image.resizable().aspectRatio(contentMode:.fill)}placeholder:{ZStack{Color.white.opacity(0.08);Image(systemName:"film").font(.largeTitle).foregroundStyle(.orange)}}.frame(height:215).clipped().clipShape(RoundedRectangle(cornerRadius:14));Text(movie.title).font(.headline).lineLimit(1);Text("\(movie.year.map(String.init) ?? "—") · \(movie.type)").font(.caption).foregroundStyle(.white.opacity(0.65));Text(movie.status.replacingOccurrences(of:"-",with:" ").uppercased()).font(.caption2.weight(.bold)).foregroundStyle(.orange)}.frame(maxWidth:.infinity,alignment:.leading)} }
struct BooksView: View {
    @EnvironmentObject var lib: MovieLibrary
    @State private var status = "all"
    @State private var query = ""
    @State private var adding = false
    @State private var editing: Book?
    private var visibleBooks: [Book] { lib.books.filter { (status == "all" || $0.status == status) && (query.isEmpty || $0.title.localizedCaseInsensitiveContains(query) || $0.author.localizedCaseInsensitiveContains(query)) } }
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                TextField("Search books", text: $query).textFieldStyle(.plain).padding(10).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12)).frame(maxWidth: 330)
                Picker("Reading status", selection: $status) { Text("All books").tag("all"); Text("Read").tag("read"); Text("Reading").tag("reading"); Text("To Read").tag("to-read") }.pickerStyle(.segmented)
                Spacer()
            }.padding(.horizontal, 24)
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: 16)], spacing: 16) {
                    ForEach(visibleBooks) { book in
                        Button { editing = book } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                Group {
                                    if let raw = book.coverURL, let url = URL(string: raw) {
                                        AsyncImage(url: url) { image in image.resizable().aspectRatio(contentMode: .fit) } placeholder: { ProgressView() }
                                            .frame(maxWidth: .infinity).frame(height: 240).background(.black.opacity(0.12))
                                    } else { Image(systemName: "book.closed.fill").font(.system(size: 36)).frame(maxWidth: .infinity).frame(height: 240).background(.ultraThinMaterial) }
                                }.clipShape(RoundedRectangle(cornerRadius: 14))
                                Text(book.title).font(.headline).lineLimit(2)
                                Text(book.author).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                                Text(book.status == "read" ? "READ" : book.status == "reading" ? "READING" : "TO READ").font(.caption2.bold()).foregroundStyle(.secondary)
                            }.padding(12).frame(maxWidth: .infinity, alignment: .leading).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18))
                        }.buttonStyle(.plain).contextMenu {
                            Button("Edit Book") { editing = book }
                            Button("Delete", role: .destructive) { lib.books.removeAll { $0.id == book.id }; lib.save() }
                        }
                    }
                }.padding(24)
            }
        }.onReceive(NotificationCenter.default.publisher(for: .addBook)) { _ in adding = true }
        .sheet(isPresented: $adding) { BookEditor { save($0) }.frame(width: 450, height: 540).padding(20).presentationBackground(.ultraThinMaterial) }
        .sheet(item: $editing) { book in BookEditor(book: book) { save($0) }.frame(width: 450, height: 540).padding(20).presentationBackground(.ultraThinMaterial) }
    }
    private func save(_ book: Book) { if let index = lib.books.firstIndex(where: { $0.id == book.id }) { lib.books[index] = book } else { lib.books.insert(book, at: 0) }; lib.save() }
}

private struct OpenLibraryResponse:Decodable { var docs:[OpenLibraryHit] }
private struct OpenLibraryHit:Decodable,Identifiable { var key:String;var title:String;var author_name:[String]?;var cover_i:Int?;var first_publish_year:Int?;var isbn:[String]?;var id:String{key};var cover:String?{cover_i.map{"https://covers.openlibrary.org/b/id/\($0)-M.jpg"}} }
struct BookEditor: View {
    var book: Book? = nil
    var onSave: (Book) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var author = ""
    @State private var status = "to-read"
    @State private var coverURL: String?
    @State private var isbn: String?
    @State private var results: [OpenLibraryHit] = []
    @State private var searching = false
    @State private var task: Task<Void, Never>?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(book == nil ? "Add Book" : "Edit Book").font(.title2.bold())
            HStack(spacing: 14) {
                Group {
                    if let coverURL, let url = URL(string: coverURL) {
                        AsyncImage(url: url) { image in image.resizable().scaledToFill() } placeholder: { ProgressView() }
                            .frame(width: 100, height: 145).clipped()
                    } else {
                        Image(systemName: "book.closed.fill").font(.largeTitle).frame(width: 100, height: 145)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                    }
                }.clipShape(RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 8) {
                    HStack { TextField("Search title", text: $title).textFieldStyle(.roundedBorder)
                        Button { Task { await search() } } label: { Image(systemName: "magnifyingglass") }.buttonStyle(.plain).accessibilityLabel("Search book covers")
                    }
                        .onChange(of: title) { _ in
                            task?.cancel()
                            task = Task { try? await Task.sleep(for: .milliseconds(450)); await search() }
                        }
                    if searching { ProgressView().controlSize(.small) }
                    ScrollView {
                        VStack(alignment: .leading, spacing: 5) {
                            ForEach(results) { hit in
                                Button {
                                    title = hit.title; author = hit.author_name?.first ?? ""
                                    coverURL = hit.cover; isbn = hit.isbn?.first; results = []
                                } label: {
                                    HStack {
                                        if let cover = hit.cover, let url = URL(string: cover) {
                                            AsyncImage(url: url) { image in image.resizable().scaledToFill() } placeholder: { Color.gray.opacity(0.2) }
                                                .frame(width: 28, height: 40).clipped()
                                        }
                                        Text(hit.title).lineLimit(1); Spacer()
                                        Text(hit.first_publish_year.map(String.init) ?? "").foregroundStyle(.secondary)
                                    }.padding(5).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
                                }.buttonStyle(.plain)
                            }
                        }
                    }.frame(maxHeight: 120)
                }
            }
            TextField("Author", text: $author).textFieldStyle(.roundedBorder)
            Picker("Status", selection: $status) {
                Text("To Read").tag("to-read"); Text("Reading").tag("reading"); Text("Read").tag("read")
            }.pickerStyle(.segmented)
            HStack {
                Spacer(); Button("Cancel") { dismiss() }
                Button(book == nil ? "Save Book" : "Save Changes") { var saved = book ?? Book(title: title); saved.title = title; saved.author = author; saved.status = status; saved.coverURL = coverURL; saved.isbn = isbn; onSave(saved); dismiss() }
                    .keyboardShortcut(.defaultAction).disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }.padding(22).onAppear { if let book { title = book.title; author = book.author; status = book.status; coverURL = book.coverURL; isbn = book.isbn } }
    }
    private func search() async {
        let q = title.trimmingCharacters(in: .whitespaces)
        guard q.count >= 3, let enc = q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://openlibrary.org/search.json?title=\(enc)&limit=6&fields=key,title,author_name,cover_i,first_publish_year,isbn") else { results = []; return }
        searching = true; defer { searching = false }
        do { let (data, _) = try await URLSession.shared.data(from: url); results = try JSONDecoder().decode(OpenLibraryResponse.self, from: data).docs }
        catch { results = [] }
    }
}

struct MovieEditor: View {
    let movie: Movie?
    let onSave: (Movie) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var type = "movie"
    @State private var status = "to-watch"
    @State private var year = ""
    @State private var notes = ""
    @State private var posterUrl = ""
    @State private var currentSeason = ""
    @State private var episodesWatched = ""
    @State private var totalEpisodes = ""
    @State private var hits:[OMDbHit] = []
    @State private var searching = false
    @FocusState private var titleFocused:Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack { VStack(alignment:.leading,spacing:4){Text(movie == nil ? "Add to library" : "Edit title").font(.title2.bold());Text("TITLE DETAILS").font(.caption2.weight(.semibold)).tracking(1.4).foregroundStyle(.secondary)};Spacer();Button { dismiss() } label:{Image(systemName:"xmark").padding(8).background(.ultraThinMaterial,in:Circle())}.buttonStyle(.plain).accessibilityLabel("Close") }
            HStack(alignment: .top, spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14).fill(.ultraThinMaterial)
                    if let url = URL(string: posterUrl), !posterUrl.isEmpty {
                        AsyncImage(url: url) { image in image.resizable().scaledToFill() } placeholder: { ProgressView() }
                    } else { Image(systemName: "film").font(.largeTitle).foregroundStyle(.secondary) }
                }.frame(width: 105, height: 150).clipShape(RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 10) {
                    TextField("Search title", text: $title).textFieldStyle(.roundedBorder).focused($titleFocused)
                        .onChange(of: title) { _ in Task { try? await Task.sleep(for: .milliseconds(500)); await searchMetadata() } }
                    if searching { ProgressView().controlSize(.small) }
                    else if !hits.isEmpty {
                        ScrollView { VStack(spacing: 5) {
                            ForEach(hits) { hit in
                                Button {
                                    title = hit.Title; year = String(hit.Year.prefix(4)); posterUrl = hit.Poster == "N/A" ? "" : hit.Poster
                                    if type == "movie" && hit.mediaType == "series" { type = "series" }; hits = []
                                } label: {
                                    HStack {
                                        AsyncImage(url: URL(string: hit.Poster)) { image in image.resizable().scaledToFill() } placeholder: { Color.gray.opacity(0.2) }.frame(width: 30, height: 42).clipped()
                                        Text(hit.Title).lineLimit(1); Spacer(); Text(hit.Year).foregroundStyle(.secondary)
                                    }.padding(5).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
                                }.buttonStyle(.plain)
                            }
                        }}.frame(maxHeight: 130)
                    } else { Text("Choose a match to fill poster and year").font(.caption).foregroundStyle(.secondary) }
                }
            }
            HStack{Picker("Type",selection:$type){ForEach(["movie","series","anime","animated-movie"],id:\.self){Text($0.capitalized).tag($0)}}.pickerStyle(.menu);Picker("Status",selection:$status){Text("To Watch").tag("to-watch");Text("Watching").tag("watching");Text("Watched").tag("watched")}.pickerStyle(.menu)}
            if type == "series" || type == "anime" {
                HStack(spacing:10) {
                    TextField("Season reached", text:$currentSeason).textFieldStyle(.plain).padding(10).background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:10))
                    TextField("Episodes watched", text:$episodesWatched).textFieldStyle(.plain).padding(10).background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:10))
                    TextField("Season total", text:$totalEpisodes).textFieldStyle(.plain).padding(10).background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:10))
                }.onChange(of:type){_ in if type != "series" && type != "anime" { currentSeason="";episodesWatched="";totalEpisodes="" }}
            }
            HStack{TextField("Year",text:$year).textFieldStyle(.plain).padding(10).background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:10));TextField("Poster URL",text:$posterUrl).textFieldStyle(.plain).padding(10).background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:10))}
            Text("Notes").font(.caption.weight(.medium));TextEditor(text:$notes).scrollContentBackground(.hidden).frame(height:90).padding(8).background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:12))
            HStack{Spacer();Button("Cancel"){dismiss()};Button("Save title"){save()}.keyboardShortcut(.defaultAction).disabled(title.trimmingCharacters(in:.whitespaces).isEmpty)}
        }
        .padding(24)
        .onAppear { title=movie?.title ?? ""; type=movie?.type ?? "movie"; status=movie?.status ?? "to-watch"; year=movie?.year.map(String.init) ?? ""; notes=movie?.notes ?? "";posterUrl=movie?.posterUrl ?? "";currentSeason=movie?.currentSeason.map(String.init) ?? "";episodesWatched=movie?.episodesWatched.map(String.init) ?? "";totalEpisodes=movie?.seasonProgress?[String(movie?.currentSeason ?? 0)]?.totalEpisodes.map(String.init) ?? movie?.totalEpisodes.map(String.init) ?? "";episodesWatched=movie?.seasonProgress?[String(movie?.currentSeason ?? 0)]?.episodesWatched.map(String.init) ?? episodesWatched }
    }
    private func searchMetadata() async { let q=title.trimmingCharacters(in:.whitespaces);guard q.count >= 3 else{hits=[];return};searching=true;defer{searching=false};guard let url=URL(string:"https://www.omdbapi.com/?apikey=trilogy&s=\(q.addingPercentEncoding(withAllowedCharacters:.urlQueryAllowed) ?? q)") else{return};do{let (data,_)=try await URLSession.shared.data(from:url);hits=try JSONDecoder().decode(OMDbResponse.self,from:data).Search ?? []}catch{hits=[]} }
    private func save() {
        var item = movie ?? Movie(id: UUID().uuidString, title: title, type: type, status: status, year: nil, posterUrl: nil, notes: nil, rating: nil, watchedDate: nil, episodesWatched: nil, totalEpisodes: nil, currentSeason: nil, seasonProgress: nil, externalId: nil, provider: nil, createdAt: ISO8601DateFormatter().string(from: Date()), updatedAt: nil)
        item.title=title; item.type=type; item.status=status; item.year=Int(year); item.notes=notes;item.posterUrl=posterUrl.isEmpty ? nil : posterUrl;item.externalId=hits.first(where:{$0.Title == title})?.imdbID ?? item.externalId;item.provider=item.externalId == nil ? item.provider : "omdb"
        if type == "series" || type == "anime" {
            item.currentSeason=Int(currentSeason); item.episodesWatched=Int(episodesWatched); item.totalEpisodes=Int(totalEpisodes)
            if let season=Int(currentSeason) { var progress=item.seasonProgress ?? [:]; progress[String(season)]=SeasonProgress(episodesWatched:Int(episodesWatched),totalEpisodes:Int(totalEpisodes));item.seasonProgress=progress }
        }
        onSave(item); dismiss()
    }
}
