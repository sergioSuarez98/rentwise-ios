//
//  Item.swift
//  rentwise_iOS
//
//  Created by sergio.suarez.local on 17/12/2026.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
