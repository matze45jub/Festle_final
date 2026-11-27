import SwiftUI

struct OrdersView: View {
    @Environment(\.managedObjectContext) private var viewContext

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Order.date, ascending: false)],
        animation: .default)
    private var orders: FetchedResults<Order>

    @Environment(\.dismiss) private var dismiss

    @State private var isShareSheetPresented = false
    @State private var showDeleteConfirmation = false
    @State private var showPinPrompt = false
    @State private var pinInput: String = ""
    @State private var pinError: Bool = false

    @State private var currentPage = 0
    private let pageSize = 20

    var body: some View {
        VStack(spacing: 0) {
            // Tabellenbereich mit ScrollView für viele Spalten
            ScrollView([.horizontal, .vertical], showsIndicators: true) {
                VStack(alignment: .leading, spacing: 0) {
                    headerRow
                        .background(Color.blue.opacity(0.2))
                    Divider()
                    if pagedOrders.isEmpty {
                        defaultOrderRow()
                        Divider()
                    } else {
                        let groupedOrders = groupOrdersByTime(orders: pagedOrders)
                        ForEach(groupedOrders.indices, id: \.self) { groupIndex in
                            let group = groupedOrders[groupIndex]
                            VStack(spacing: 0) {
                                ForEach(group, id: \.self) { order in
                                    orderRow(for: order)
                                    Divider()
                                }
                                .frame(maxHeight: .infinity, alignment: .top)
                            }
                            .background(groupIndex % 2 == 0 ? Color(UIColor.systemBackground) : Color(UIColor.secondarySystemBackground))
                        }
                    }
                }
            }

            // Paginierungsleiste
            HStack {
                Button(action: {
                    if currentPage > 0 { currentPage -= 1 }
                }) {
                    Text("Zurück")
                        .foregroundStyle(.red) // oder .foregroundColor(.red) für ältere SwiftUI-Versionen
                }
                .disabled(currentPage == 0)

                Text("Seite \(currentPage + 1) von \(max(1, (orders.count + pageSize - 1) / pageSize))")
                    .font(.footnote)
                    .frame(minWidth: 80)

                Button(action: {
                    if (currentPage + 1) * pageSize < orders.count { currentPage += 1 }
                }) {
                    Text("Vorwärts")
                        .foregroundStyle(.red)
                }
                .disabled((currentPage + 1) * pageSize >= orders.count)
            }
            .padding(.vertical, 8)


            // Aktionsbuttons
            HStack(spacing: 12) {
                Button(action: { dismiss() }) {
                    Text("Zurück")
                        .font(.system(size: 14))
                        .padding(8)
                        .frame(maxWidth: 250)
                        .background(Color(red: 231/255, green: 76/255, blue: 60/255))
                        .foregroundColor(.white)
                        .cornerRadius(6)
                }
                Button(action: shareData) {
                    Text("Teilen")
                        .font(.system(size: 14))
                        .padding(8)
                        .frame(maxWidth: 250)
                        .background(Color(red: 55/255, green: 126/255, blue: 191/255))
                        .foregroundColor(.white)
                        .cornerRadius(6)
                }
                Button(action: { showPinPrompt = true }) {
                    Text("Daten löschen")
                        .font(.system(size: 14))
                        .padding(8)
                        .frame(maxWidth: 250)
                        .background(Color(red: 231/255, green: 76/255, blue: 60/255))
                        .foregroundColor(.white)
                        .cornerRadius(6)
                }
            }
            .padding()
            .padding(.bottom, -10)
        }
        // Feste Fußzeile am unteren Rand
        .safeAreaInset(edge: .bottom) {
            HStack {
                Spacer()
                Text("copyright @ M1Wundi")
                    .font(.system(size: 12))
                    .foregroundColor(Color(red: 193/255, green: 53/255, blue: 29/255))
                    .padding(4)
                    .padding(.bottom, 16) // 16 Punkte mehr Abstand nach unten
                    .frame(height: 5) // Feste Höhe von 40 Punkten
                Spacer()
            }
            .background(Color(red: 230/255, green: 240/255, blue: 250/255))
        }
        // Alerts und Sheets
        .alert("PIN eingeben", isPresented: $showPinPrompt) {
            SecureField("PIN", text: $pinInput)
            Button("Abbrechen", role: .cancel) {
                pinInput = ""
                pinError = false
            }
            Button("Bestätigen") {
                if pinInput == "2309" {
                    pinInput = ""
                    pinError = false
                    showPinPrompt = false
                    showDeleteConfirmation = true
                } else {
                    pinError = true
                }
            }
        } message: {
            if pinError {
                Text("Falsche PIN. Bitte erneut versuchen.")
            } else {
                Text("Bitte gib die PIN ein, um alle Daten zu löschen.")
            }
        }
        .alert(isPresented: $showDeleteConfirmation) {
            Alert(
                title: Text("Daten löschen"),
                message: Text("Willst Du wirklich alle Daten löschen? Das kann nicht rückgängig gemacht werden!"),
                primaryButton: .destructive(Text("Löschen")) { deleteData() },
                secondaryButton: .cancel(Text("Abbrechen"))
            )
        }
        .sheet(isPresented: $isShareSheetPresented) {
            ActivityViewController(activityItems: [exportTableData()])
        }
    }

    // MARK: - Paginierung
    private var pagedOrders: [Order] {
        let start = currentPage * pageSize
        let end = min(start + pageSize, orders.count)
        if start >= end { return [] }
        return Array(orders[start..<end])
    }

    // MARK: - Tabellenkopf
    private var headerRow: some View {
        HStack(spacing: 0) {
            Text("Datum").bold().font(.system(size: 14)).multilineTextAlignment(.center).frame(width: 50)
            Text("Zeit").bold().font(.system(size: 14)).multilineTextAlignment(.center).frame(width: 70)
            Text("Produkt").bold().font(.system(size: 14)).multilineTextAlignment(.center).frame(width: 220)
            Text("Menge").bold().font(.system(size: 14)).multilineTextAlignment(.center).frame(width: 50)
            Text("E.-\nPreis\n(€)").bold().font(.system(size: 14)).multilineTextAlignment(.center).frame(width: 80)
            Text("E.-\nPfand\n(€)").bold().font(.system(size: 14)).multilineTextAlignment(.center).frame(width: 80)
            Text("G.-\nPreis\n(€)").bold().font(.system(size: 14)).multilineTextAlignment(.center).frame(width: 80)
            Text("G.-\nPfand\n(€)").bold().font(.system(size: 14)).multilineTextAlignment(.center).frame(width: 80)
            Text("Gesamt\n(€)").bold().font(.system(size: 14)).multilineTextAlignment(.center).frame(width: 80)
            Text("Pfand-\nrück-\ngabe\n(€)").bold().font(.system(size: 14)).multilineTextAlignment(.center).frame(width: 80)
            Text("Zu\nzahlen\n(€)").bold().font(.system(size: 14)).multilineTextAlignment(.center).frame(width: 80)
            Text("Gezahlt\n(€)").bold().font(.system(size: 14)).multilineTextAlignment(.center).frame(width: 80)
            Text("Rück-\ngeld\n(€)").bold().font(.system(size: 14)).multilineTextAlignment(.center).frame(width: 80)
            Text("Bon\n(€)").bold().font(.system(size: 14)).multilineTextAlignment(.center).frame(width: 80)
            Text("Bar\n(€)").bold().font(.system(size: 14)).multilineTextAlignment(.center).frame(width: 80)
            Text("Karte\n(€)").bold().font(.system(size: 14)).multilineTextAlignment(.center).frame(width: 80)
        }
    }

    // MARK: - Default-Zeile bei leeren Daten
    private func defaultOrderRow(
        paymentBon: Double = 5.00,
        paymentCash: Double = 10.00,
        paymentCard: Double = 7.50
    ) -> some View {
        HStack(alignment: .top, spacing: 0) {
            Text(Date(), formatter: dateFormatter).frame(width: 50).font(.system(size: 14))
            Text(Date(), formatter: timeFormatter).frame(width: 70).font(.system(size: 14))
            Text("Nur eine Testzeile").frame(width: 220, alignment: .leading).lineLimit(1).font(.system(size: 14))
            Text("0").frame(width: 50).font(.system(size: 14))
            Text(String(format:"%.2f", 0.00)).frame(width: 80).font(.system(size: 14))
            Text(String(format:"%.2f", 0.00)).frame(width: 80).font(.system(size: 14))
            Text(String(format:"%.2f", 0.00)).frame(width: 80).font(.system(size: 14))
            Text(String(format:"%.2f", 0.00)).frame(width: 80).font(.system(size: 14))
            Text(String(format:"%.2f", 0.00)).frame(width: 80).font(.system(size: 14))
            Text(String(format:"%.2f", 5.00)).frame(width: 80).font(.system(size: 14))
            Text(String(format:"%.2f", -5.00)).frame(width: 80).font(.system(size: 14))
            Text(String(format:"%.2f", 0.01)).frame(width: 80).font(.system(size: 14))
            Text(String(format:"%.2f", 5.01)).frame(width: 80).font(.system(size: 14))
            Text(String(format:"%.2f", paymentBon)).frame(width: 80).font(.system(size: 14))
            Text(String(format:"%.2f", paymentCash)).frame(width: 80).font(.system(size: 14))
            Text(String(format:"%.2f", paymentCard)).frame(width: 80).font(.system(size: 14))
        }
        .padding(.vertical, 4)
    }

    // MARK: - Zeile für eine Order
    private func orderRow(for order: Order) -> some View {
        HStack(alignment: .top, spacing: 0) {
            Text(order.date ?? Date(), formatter: dateFormatter).frame(width: 50).font(.system(size: 14))
            Text(order.date ?? Date(), formatter: timeFormatter).frame(width: 70).font(.system(size: 14))
            Text(order.product ?? "Unbekannt").frame(width: 220, alignment: .leading).lineLimit(1).font(.system(size: 14))
            Text("\(order.quantity)").frame(width: 50).font(.system(size: 14))
            Text(String(format:"%.2f", order.unitPrice)).frame(width: 80).font(.system(size: 14))
            Text(String(format:"%.2f", order.unitDeposit)).frame(width: 80).font(.system(size: 14))
            Text(String(format:"%.2f", order.totalPrice)).frame(width: 80).font(.system(size: 14))
            Text(String(format:"%.2f", order.totalDeposit)).frame(width: 80).font(.system(size: 14))
            Text(String(format:"%.2f", order.totalAmount)).frame(width: 80).font(.system(size: 14))
            Text(String(format:"%.2f", order.depositReturn)).frame(width: 80).font(.system(size: 14))
            Text(String(format:"%.2f", order.amountDue)).frame(width: 80).font(.system(size: 14))
            Text(String(format:"%.2f", order.amountPaid)).frame(width: 80).font(.system(size: 14))
            Text(String(format:"%.2f", order.change)).frame(width: 80).font(.system(size: 14))
            Text(String(format:"%.2f", order.paymentBon)).frame(width: 80).font(.system(size: 14))
            Text(String(format:"%.2f", order.paymentCash)).frame(width: 80).font(.system(size: 14))
            Text(String(format:"%.2f", order.paymentCard)).frame(width: 80).font(.system(size: 14))
        }
        .padding(.vertical, 4)
    }

    // MARK: - Gruppierung nach Zeit für aktuelle Seite
    private func groupOrdersByTime(orders: [Order]) -> [[Order]] {
        var groupedOrders = [[Order]]()
        for order in orders {
            guard let date = order.date else { continue }
            if let lastGroup = groupedOrders.last,
               let lastDate = lastGroup.first?.date,
               Calendar.current.isDate(date, equalTo: lastDate, toGranularity: .second) {
                groupedOrders[groupedOrders.count - 1].append(order)
            } else {
                groupedOrders.append([order])
            }
        }
        return groupedOrders
    }

    // MARK: - Daten löschen
    private func deleteData() {
        for order in orders {
            viewContext.delete(order)
        }
        do {
            try viewContext.save()
        } catch {
            print("Fehler beim Löschen der Daten \(error.localizedDescription)")
        }
    }

    // MARK: - Teilen
    private func shareData() {
        let csvData = exportTableData()
        let fileName = "Orders.csv"
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        do {
            try csvData.write(to: tempURL, atomically: true, encoding: .utf8)
            isShareSheetPresented = true
        } catch {
            print("Fehler beim Erstellen der CSV-Datei: \(error.localizedDescription)")
        }
    }

    private func exportTableData() -> String {
        var tableData = "Datum,Zeit,Produkt,Menge,E.-Preis (€),E.-Pfand (€),G.-Preis (€),G.-Pfand (€),Gesamt (€),Pfandrückgabe (€),Zu zahlen (€),Gezahlt (€),Rückgeld (€), Bonzahlung (€),Barzahlung (€),Kartenzahlung (€)\n"
        for order in orders {
            let row =
            "\(dateFormatter.string(from: order.date ?? Date())),\(timeFormatter.string(from: order.date ?? Date())),\(order.product ?? "Unbekannt"),\(order.quantity),\(String(format: "%.2f", order.unitPrice)),\(String(format: "%.2f", order.unitDeposit)),\(String(format: "%.2f", order.totalPrice)),\(String(format: "%.2f", order.totalDeposit)),\(String(format: "%.2f", order.totalAmount)),\(String(format: "%.2f", order.depositReturn)),\(String(format: "%.2f", order.amountDue)),\(String(format: "%.2f", order.amountPaid)),\(String(format: "%.2f", order.change)),\(String(format: "%.2f", order.paymentBon)),\(String(format: "%.2f", order.paymentCash)),\(String(format: "%.2f", order.paymentCard))\n"
            tableData += row
        }
        return tableData
    }

    struct ActivityViewController: UIViewControllerRepresentable {
        let activityItems: [Any]
        func makeUIViewController(context: Context) -> UIActivityViewController {
            UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
        }
        func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
    }

    private let dateFormatter : DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "d.M.yy"
        return formatter
    }()

    private let timeFormatter : DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeStyle = .medium
        return formatter
    }()
}
