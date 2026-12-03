import Darwin

struct CPUSampler {
    private struct Ticks {
        let user: UInt32
        let system: UInt32
        let nice: UInt32
        let idle: UInt32

        func utilization(since previous: Ticks) -> Double {
            let busy = UInt64(user &- previous.user)
                + UInt64(system &- previous.system)
                + UInt64(nice &- previous.nice)
            let total = busy + UInt64(idle &- previous.idle)
            guard total > 0 else { return 0 }
            return Double(busy) / Double(total)
        }
    }

    private var previous: [Ticks] = []

    mutating func sample() -> [Double]? {
        let host = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_, host) }
        var processorCount: natural_t = 0
        var info: processor_info_array_t?
        var infoCount: mach_msg_type_number_t = 0

        let result = host_processor_info(
            host, PROCESSOR_CPU_LOAD_INFO, &processorCount, &info, &infoCount
        )
        guard result == KERN_SUCCESS, let info else {
            previous = []
            return nil
        }
        defer {
            vm_deallocate(
                mach_task_self_, vm_address_t(UInt(bitPattern: info)),
                vm_size_t(Int(infoCount) * MemoryLayout<integer_t>.stride)
            )
        }

        let stride = Int(CPU_STATE_MAX)
        let count = Int(processorCount)
        guard count > 0, count * stride <= Int(infoCount) else {
            previous = []
            return nil
        }

        let current = (0..<count).map { index in
            let cpu = info.advanced(by: index * stride)
            return Ticks(
                user: UInt32(bitPattern: cpu[Int(CPU_STATE_USER)]),
                system: UInt32(bitPattern: cpu[Int(CPU_STATE_SYSTEM)]),
                nice: UInt32(bitPattern: cpu[Int(CPU_STATE_NICE)]),
                idle: UInt32(bitPattern: cpu[Int(CPU_STATE_IDLE)])
            )
        }
        defer { previous = current }
        guard previous.count == current.count else { return nil }
        return zip(current, previous).map { $0.utilization(since: $1) }
    }
}
