import Foundation
import IOKit

enum CPUKind: String {
    case efficiency = "E"
    case performance = "P"
}

func readCPUKinds() -> [Int: CPUKind] {
    let cpus = IORegistryEntryFromPath(kIOMainPortDefault, "IODeviceTree:/cpus")
    guard cpus != 0 else { return [:] }
    defer { IOObjectRelease(cpus) }

    var children: io_iterator_t = 0
    guard IORegistryEntryGetChildIterator(cpus, kIODeviceTreePlane, &children) == KERN_SUCCESS
    else { return [:] }
    defer { IOObjectRelease(children) }

    var kinds: [Int: CPUKind] = [:]
    while case let cpu = IOIteratorNext(children), cpu != 0 {
        defer { IOObjectRelease(cpu) }
        let id = IORegistryEntryCreateCFProperty(cpu, "logical-cpu-id" as CFString,
                                                kCFAllocatorDefault, 0)?.takeRetainedValue()
        let cluster = IORegistryEntryCreateCFProperty(cpu, "cluster-type" as CFString,
                                                     kCFAllocatorDefault, 0)?.takeRetainedValue()
        let clusterName = (cluster as? String) ?? (cluster as? Data).flatMap {
            String(bytes: $0.prefix(while: { $0 != 0 }), encoding: .ascii)
        }
        if let index = id as? Int, let clusterName, let kind = CPUKind(rawValue: clusterName) {
            kinds[index] = kind
        }
    }
    return kinds
}
