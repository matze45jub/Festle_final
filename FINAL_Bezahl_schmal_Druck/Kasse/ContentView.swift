import SwiftUI
import WebKit
import CoreData

struct ContentView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var navigateToOrders = false
    @State private var backupTimer: Timer?
    @StateObject private var printerManager = PrinterBluetoothManager()
    @State private var isPaymentCompleted = false
    @State private var webViewRef: WKWebView? = nil

    var body: some View {
        NavigationStack {
            VStack {
                WebView(
                    htmlFileName: "KasseForApp",
                    onNavigateToOrders: {
                        navigateToOrders = true
                    },
                    onSaveOrder: saveOrder,
                    isPaymentCompleted: $isPaymentCompleted,
                    webViewRef: $webViewRef // Binding für die WebView-Referenz
                )
                 .edgesIgnoringSafeArea(.all)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(Color.white)
            .navigationDestination(isPresented: $navigateToOrders) {
                OrdersView()
            }
            .onAppear {
                startBackupTimer()
            }
            .onDisappear {
                stopBackupTimer()
            }
        }
    }




    // Timer-Logik
    private func startBackupTimer() {
        backupTimer?.invalidate()
        backupTimer = Timer.scheduledTimer(withTimeInterval: 900, repeats: true) { _ in
            saveOrdersBackup()
        }
        // Optional: Sofort ein erstes Backup beim Start
        saveOrdersBackup()
    }

    private func stopBackupTimer() {
        backupTimer?.invalidate()
        backupTimer = nil
    }

    // Backup-Funktion: Holt alle Orders und speichert als CSV
    private func saveOrdersBackup() {
        let fetchRequest: NSFetchRequest<Order> = Order.fetchRequest()
        fetchRequest.sortDescriptors = [NSSortDescriptor(keyPath: \Order.date, ascending: false)]
        do {
            let orders = try viewContext.fetch(fetchRequest)
            let csvData = exportTableData(orders: orders)
            let fileName = "TempExport.csv"
            if let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
                let fileURL = dir.appendingPathComponent(fileName)
                try csvData.write(to: fileURL, atomically: true, encoding: .utf8)
                print("Backup gespeichert: \(fileURL)")
            }
        } catch {
            print("Fehler beim Backup: \(error)")
        }
    }

    // CSV-Export für alle Orders
    private func exportTableData(orders: [Order]) -> String {
        var tableData = "Datum,Zeit,Produkt,Menge,E.-Preis (€),E.-Pfand (€),G.-Preis (€),G.-Pfand (€),Gesamt (€),Pfandrückgabe (€),Zu zahlen (€),Gezahlt (€),Rückgeld (€),Bonzahlung (€),Barzahlung (€),Kartenzahlung (€)\n"
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "d.M.yy"
        let timeFormatter = DateFormatter()
        timeFormatter.timeStyle = .medium

        for order in orders {
            let row =
            "\(dateFormatter.string(from: order.date ?? Date())),\(timeFormatter.string(from: order.date ?? Date())),\(order.product ?? "Unbekannt"),\(order.quantity),\(String(format: "%.2f", order.unitPrice)),\(String(format: "%.2f", order.unitDeposit)),\(String(format: "%.2f", order.totalPrice)),\(String(format: "%.2f", order.totalDeposit)),\(String(format: "%.2f", order.totalAmount)),\(String(format: "%.2f", order.depositReturn)),\(String(format: "%.2f", order.amountDue)),\(String(format: "%.2f", order.amountPaid)),\(String(format: "%.2f", order.change)),\(String(format: "%.2f", order.paymentBon)),\(String(format: "%.2f", order.paymentCash)),\(String(format: "%.2f", order.paymentCard))\n"
            tableData += row
        }
        return tableData
    }

    // Bestehende saveOrder-Funktion bleibt unverändert
    private func saveOrder(data: [String: Any]) {
        // Überprüfung der Datenstruktur
        guard let orders = data["orders"] as? [[String: Any]],
              let paymentInfo = data["paymentInfo"] as? [String: Any] else {
            print("Ungültige Datenstruktur: Erwartet 'orders' und 'paymentInfo' als Dictionary.")
           
            
            do {
                try viewContext.save()
                isPaymentCompleted = true
                print("Bezahlung erfolgreich abgeschlossen ✅")
                webViewRef?.evaluateJavaScript("paymentCompleted()")
            } catch {
                print("⚠️ Fehler beim Speichern der Bezahlung: \(error)")
            }
            
            return // WICHTIG: return nicht vergessen!
            
            
            
        }
          
          // Debugging-Ausgaben für empfangene Daten
          print("Empfangene Bestellungen:", orders)
          print("Zahlungsinformationen:", paymentInfo)
          
          withAnimation {
              for (index, orderData) in orders.enumerated() {
                  // Erstellen eines neuen Core Data-Objekts
                  let newOrder = Order(context: viewContext)
                  newOrder.date = Date()
                  newOrder.product = orderData["product"] as? String ?? ""
                  newOrder.quantity = Int16(orderData["quantity"] as? Int ?? 0)
                  newOrder.unitPrice = orderData["unitPrice"] as? Double ?? 0.0
                  newOrder.unitDeposit = orderData["unitDeposit"] as? Double ?? 0.0
                  newOrder.totalPrice = orderData["totalPrice"] as? Double ?? 0.0
                  newOrder.totalDeposit = orderData["totalDeposit"] as? Double ?? 0.0
                  newOrder.totalAmount = orderData["totalAmount"] as? Double ?? 0.0
                  
                  // Festlegen von isLastRow für die letzte Bestellung
                  newOrder.isLastRow = index == orders.count - 1
                  
                  if newOrder.isLastRow {
                      newOrder.amountDue = paymentInfo["amountDue"] as? Double ?? 0.0
                      newOrder.amountPaid = paymentInfo["payment"] as? Double ?? 0.0
                      newOrder.change = paymentInfo["changeAmount"] as? Double ?? 0.0
                      newOrder.depositReturn = paymentInfo["depositReturn"] as? Double ?? 0.0
                      // Zahlungsarten übernehmen
                      newOrder.paymentBon = paymentInfo["paymentBon"] as? Double ?? 0.0
                      newOrder.paymentCash = paymentInfo["paymentCash"] as? Double ?? 0.0
                      newOrder.paymentCard = paymentInfo["paymentCard"] as? Double ?? 0.0
                  }
              }
              
              // Speichern der Daten in Core Data mit Fehlerbehandlung
              do {
                  try viewContext.save()
                  print("Bestellung erfolgreich gespeichert!")
                  isPaymentCompleted = true // Bezahlstatus setzen HIER
              } catch {
                  let nsError = error as NSError
                  print("Fehler beim Speichern der Bestellung:", nsError.localizedDescription)
              }
          }
      }
}
