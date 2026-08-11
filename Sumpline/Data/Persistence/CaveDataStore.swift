import CoreData
import Foundation

public final class CaveDataStore: @unchecked Sendable {
    public enum Location: Sendable {
        case onDisk
        case inMemory
    }

    nonisolated(unsafe) private static let sharedModel: NSManagedObjectModel = CaveModelBuilder.makeModel()
    private let container: NSPersistentContainer

    public init(location: Location = .onDisk, name: String = "SumplineSurvey") throws {
        let persistentContainer = NSPersistentContainer(name: name, managedObjectModel: Self.sharedModel)

        switch location {
        case .inMemory:
            let description = NSPersistentStoreDescription()
            description.type = NSInMemoryStoreType
            description.shouldAddStoreAsynchronously = false
            persistentContainer.persistentStoreDescriptions = [description]
        case .onDisk:
            for description in persistentContainer.persistentStoreDescriptions {
                description.shouldAddStoreAsynchronously = false
            }
        }

        var storeLoadError: Error?
        persistentContainer.loadPersistentStores { _, error in
            storeLoadError = error
        }
        if let storeLoadError {
            throw CaveError.storeFailure(storeLoadError.localizedDescription)
        }

        persistentContainer.viewContext.automaticallyMergesChangesFromParent = true
        persistentContainer.viewContext.mergePolicy = NSMergePolicy.mergeByPropertyObjectTrump
        self.container = persistentContainer
    }

    @concurrent
    public func perform<T: Sendable>(
        _ body: @escaping @Sendable (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        try await withCheckedThrowingContinuation { continuation in
            container.performBackgroundTask { context in
                context.mergePolicy = NSMergePolicy.mergeByPropertyObjectTrump
                do {
                    continuation.resume(returning: try body(context))
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
}
