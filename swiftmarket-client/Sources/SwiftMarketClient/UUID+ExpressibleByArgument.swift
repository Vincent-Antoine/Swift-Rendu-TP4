import ArgumentParser
import Foundation

#if !canImport(Darwin)
extension UUID: ExpressibleByArgument {
    public init?(argument: String) {
        self.init(uuidString: argument)
    }
}
#endif
