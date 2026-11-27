//
//  PrinterBluetoothManager.swift
//  Kasse
//
//  Created by fam.wunderlich on 21.06.25.
//


// In der Datei, wo PrinterBluetoothManager definiert ist (z.B. PrinterBluetoothManager.swift)
import CoreBluetooth

class PrinterBluetoothManager: NSObject, ObservableObject, CBCentralManagerDelegate { // <- ObservableObject hinzufügen
    var centralManager: CBCentralManager?
    
    override init() {
        super.init()
        centralManager = CBCentralManager(delegate: self, queue: nil)
    }
    
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            print("Bluetooth aktiviert")
        default:
            print("Bluetooth nicht verfügbar")
        }
    }
}

