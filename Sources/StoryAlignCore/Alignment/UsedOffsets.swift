// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Rich Waters
//
//  UsedOffsetsProtocol.swift
//  StoryAlign
//
//  Created by Rich Waters on 8/31/26.
//

import Synchronization
import os

protocol UsedOffsetsProtocol : Sendable {
    init(count:Int)
    func markUsed(index:Int, start:Int, end:Int)
    func startsAfter( index:Int ) -> Int
    func endsBefore( index:Int ) -> Int
}

class UsedOffsetsFactory {
    static func usedOffsets(count:Int) -> UsedOffsetsProtocol {
        if #available(iOS 18.0, *) {
            return UsedOffsets(count: count )
        }
        return UsedOffsets_iOS17(count:count)
    }
}

@available(iOS 18.0, *)
final class UsedOffsets: UsedOffsetsProtocol {
    private let offsetsMutex: Mutex<[(start: Int, end: Int)]>
    
    init(count:Int) {
        let initial = Array(0..<count).map { _ in (start: 0, end: 0) }
        self.offsetsMutex = Mutex(initial)
    }

    func markUsed(index:Int, start:Int, end:Int) {
        offsetsMutex.withLock { arr in
            arr[index] = (start: start, end: end)
        }
    }
    
    func startsAfter( index:Int ) -> Int {
        offsetsMutex.withLock { offsetsArr in
            var i = index - 1
            while( i >= 0 ) {
                let offset = offsetsArr[i]
                if offset.end != 0 {
                    return offset.end
                }
                if offset.start != 0 {
                    return offset.start
                }
                i -= 1
            }
            return 0
        }
    }
    func endsBefore( index:Int ) -> Int {
        offsetsMutex.withLock { offsetsArr in
            var i = index + 1
            while( i < offsetsArr.count ) {
                let offset = offsetsArr[i]
                if offset.start != 0 {
                    return offset.start
                }
                i += 1
            }
            return 0
        }
    }
}


////////////////////////////////////////
// MARK: iOS17
//
final class UsedOffsets_iOS17 : UsedOffsetsProtocol {
    let offsetsMutex:OSAllocatedUnfairLock<[(start: Int, end: Int)]>

    init(count:Int) {
        let initial = Array(0..<count).map { _ in (start: 0, end: 0) }
        self.offsetsMutex = OSAllocatedUnfairLock(initialState: initial)
    }

    func markUsed(index:Int, start:Int, end:Int) {
        offsetsMutex.withLock { arr in
            arr[index] = (start: start, end: end)
        }
    }

    func startsAfter( index:Int ) -> Int {
        offsetsMutex.withLock { offsetsArr in
            var i = index - 1
            while( i >= 0 ) {
                let offset = offsetsArr[i]
                if offset.end != 0 {
                    return offset.end
                }
                if offset.start != 0 {
                    return offset.start
                }
                i -= 1
            }
            return 0
        }
    }
    func endsBefore( index:Int ) -> Int {
        offsetsMutex.withLock { offsetsArr in
            var i = index + 1
            while( i < offsetsArr.count ) {
                let offset = offsetsArr[i]
                if offset.start != 0 {
                    return offset.start
                }
                i += 1
            }
            return 0
        }
    }
}
