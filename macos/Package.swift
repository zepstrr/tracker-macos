// swift-tools-version: 5.9
import PackageDescription
let package = Package(name:"Tracker", platforms:[.macOS(.v14)], products:[.executable(name:"Tracker",targets:["MovieTracker"])], targets:[.executableTarget(name:"MovieTracker",path:"MovieTracker")])
