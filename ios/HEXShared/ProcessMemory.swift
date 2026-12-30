import Darwin
#if DEBUG
import Foundation
#endif

/// This process's memory as the kernel counts it, or nil when it can't be read.
nonisolated func processMemory() -> task_vm_info_data_t? {
    var info = task_vm_info_data_t()
    var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
    let result = withUnsafeMutablePointer(to: &info) {
        $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
            task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
        }
    }
    return result == KERN_SUCCESS ? info : nil
}

#if DEBUG
nonisolated func keyboardMemorySummary(_ info: task_vm_info_data_t?, headroom: Int) -> String {
    func megabytes(_ bytes: (some BinaryInteger)?) -> Double {
        guard let bytes else { return -1 }
        return Double(bytes) / 1_048_576
    }
    return String(
        format: "[footprint %.1f MB, peak %.1f MB, headroom %.1f MB, internal %.1f MB, compressed %.1f MB]",
        megabytes(info?.phys_footprint),
        megabytes(info?.ledger_phys_footprint_peak),
        megabytes(headroom),
        megabytes(info?.internal),
        megabytes(info?.compressed)
    )
}
#endif
