import SwiftUI
import CoreBluetooth

struct DeviceListView: View {
    @ObservedObject var bluetoothManager: BluetoothManager
    @State private var showingAlert = false
    @State private var alertMessage = ""
    
    // Optimización: Cache de vista para mejor rendimiento
    @State private var cachedDevicesCount = 0
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Header con estado de conexión
                VStack(spacing: 8) {
                    HStack {
                        Circle()
                            .fill(bluetoothManager.isConnected ? Color.green : Color.red)
                            .frame(width: 12, height: 12)
                            // Reducir animaciones para mejor rendimiento
                            .animation(.none, value: bluetoothManager.isConnected)
                        
                        Text(bluetoothManager.connectionStatus)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        if bluetoothManager.isScanning {
                            ProgressView()
                                .scaleEffect(0.8)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 12)
                    .background(Color(.secondarySystemBackground))
                    
                    // Botones de acción
                    HStack(spacing: 16) {
                        Button(action: {
                            if bluetoothManager.bluetoothState == .poweredOn {
                                bluetoothManager.startScanning()
                            } else {
                                showBluetoothAlert()
                            }
                        }) {
                            HStack {
                                Image(systemName: "magnifyingglass")
                                Text(bluetoothManager.isScanning ? "Buscando..." : "Buscar")
                            }
                            .font(.subheadline)
                            .foregroundColor(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 20)
                                    .fill(bluetoothManager.isScanning ? Color.orange : Color.blue)
                            )
                        }
                        .disabled(bluetoothManager.isScanning || bluetoothManager.bluetoothState != .poweredOn)
                        
                        if bluetoothManager.isConnected {
                            Button(action: {
                                bluetoothManager.disconnect()
                            }) {
                                HStack {
                                    Image(systemName: "wifi.slash")
                                    Text("Desconectar")
                                }
                                .font(.subheadline)
                                .foregroundColor(.white)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 10)
                                .background(
                                    RoundedRectangle(cornerRadius: 20)
                                        .fill(Color.red)
                                )
                            }
                        }
                        
                        Spacer()
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 12)
                }
                .background(Color(.secondarySystemBackground))
                
                Divider()
                
                // Lista de dispositivos
                if bluetoothManager.discoveredDevices.isEmpty {
                    VStack(spacing: 20) {
                        Spacer()
                        
                        Image(systemName: "antenna.radiowaves.left.and.right")
                            .font(.system(size: 60))
                            .foregroundColor(.gray.opacity(0.5))
                        
                        Text("❌ No aparece JDY-31-SPP por nombre")
                            .font(.title3)
                            .foregroundColor(.red)
                            .fontWeight(.semibold)
                        
                        Text("Tu JDY-31-SPP podría aparecer con otro nombre. Busca dispositivos desconocidos e intenta conectarte.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                        
                        VStack(spacing: 8) {
                            Text("Nombres posibles de JDY-31-SPP:")
                                .font(.headline)
                                .foregroundColor(.orange)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("• Dispositivo [números/letras]")
                                Text("• UART, BLE, SPP")
                                Text("• IOT[números/letras]")
                                Text("• Bluetooth Device")
                                Text("• Sin nombre específico")
                            }
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.horizontal)
                            .padding(.vertical, 8)
                            .background(Color(.tertiarySystemBackground))
                            .cornerRadius(8)
                        }
                        
                        VStack(spacing: 12) {
                            Text("Configuración JDY-31-SPP para iOS:")
                                .font(.headline)
                                .foregroundColor(.orange)
                            
                            VStack(alignment: .leading, spacing: 6) {
                                Text("1. Conecta JDY-31 a PC/Android")
                                Text("2. Envía: AT+TYPE0 (modo BLE)")
                                Text("3. Envía: AT+BAUD4 (9600 bps)")
                                Text("4. Envía: AT+RESET")
                                Text("5. Ahora podrá conectarse desde iOS")
                            }
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.horizontal)
                            .padding(.vertical, 8)
                            .background(Color(.tertiarySystemBackground))
                            .cornerRadius(8)
                        }
                        
                        // Botones de búsqueda específica
                        VStack(spacing: 8) {
                            Button(action: {
                                bluetoothManager.searchKnownJDY()
                            }) {
                                HStack {
                                    Image(systemName: "iphone")
                                    Text("Buscar en iPhone")
                                }
                                .font(.subheadline)
                                .foregroundColor(.white)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 10)
                                .background(Color.blue)
                                .cornerRadius(20)
                            }
                            .disabled(bluetoothManager.isScanning)
                            
                            Button(action: {
                                bluetoothManager.intensiveSearch()
                            }) {
                                HStack {
                                    Image(systemName: "magnifyingglass.circle")
                                    Text("Búsqueda SÚPER Intensiva")
                                }
                                .font(.subheadline)
                                .foregroundColor(.white)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 10)
                                .background(Color.orange)
                                .cornerRadius(20)
                            }
                            .disabled(bluetoothManager.isScanning)
                        }
                        
                        Spacer()
                    }
                    .padding()
                } else {
                    List {
                        ForEach(bluetoothManager.discoveredDevices, id: \.identifier) { device in
                            DeviceRow(
                                device: device,
                                isConnected: bluetoothManager.connectedDevice?.identifier == device.identifier,
                                isConnecting: bluetoothManager.connectionStatus.contains("Conectando") && 
                                             bluetoothManager.connectedDevice?.identifier == device.identifier
                            ) {
                                bluetoothManager.connect(to: device)
                            }
                        }
                    }
                    .listStyle(PlainListStyle())
                }
            }
            .navigationTitle("Dispositivos Bluetooth")
            .navigationBarTitleDisplayMode(.large)
            .alert("Bluetooth no disponible", isPresented: $showingAlert) {
                Button("OK") { }
            } message: {
                Text(alertMessage)
            }
        }
    }
    
    private func showBluetoothAlert() {
        switch bluetoothManager.bluetoothState {
        case .poweredOff:
            alertMessage = "Por favor, activa Bluetooth en Configuración."
        case .unauthorized:
            alertMessage = "Esta app necesita permisos de Bluetooth. Ve a Configuración > Privacidad > Bluetooth."
        case .unsupported:
            alertMessage = "Este dispositivo no soporta Bluetooth LE."
        default:
            alertMessage = "Bluetooth no está disponible en este momento."
        }
        showingAlert = true
    }
}

struct DeviceRow: View {
    let device: CBPeripheral
    let isConnected: Bool
    let isConnecting: Bool
    let onConnect: () -> Void
    
    var body: some View {
        HStack(spacing: 16) {
            // Icono del dispositivo
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(deviceColor.opacity(0.1))
                    .frame(width: 50, height: 50)
                
                Image(systemName: deviceIcon)
                    .font(.title2)
                    .foregroundColor(deviceColor)
            }
            
            // Información del dispositivo
            VStack(alignment: .leading, spacing: 4) {
                Text(displayName)
                    .font(.headline)
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                HStack(spacing: 8) {
                    Text("ID: \(device.identifier.uuidString.prefix(8))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .font(.monospaced(.caption)())
                    
                    // Indicador de tipo de dispositivo mejorado para JDY-31-SPP
                    if let name = device.name {
                        if name.lowercased().contains("jdy") || name.lowercased().contains("spp") {
                            Text("• JDY-31-SPP ✅")
                                .font(.caption)
                                .foregroundColor(.orange)
                                .fontWeight(.semibold)
                        } else if name.lowercased().contains("uart") || name.lowercased().contains("ble") {
                            Text("• Posible JDY-31 🤔")
                                .font(.caption)
                                .foregroundColor(.orange)
                        } else if name.lowercased().contains("iot") || name.hasPrefix("Dispositivo") {
                            Text("• Posible JDY-31 🤔")
                                .font(.caption)
                                .foregroundColor(.orange)
                        } else if name.lowercased().contains("hc-") {
                            Text("• HC-05/06")
                                .font(.caption)
                                .foregroundColor(.blue)
                        } else if name.lowercased().contains("esp") {
                            Text("• ESP32")
                                .font(.caption)
                                .foregroundColor(.purple)
                        } else if name.lowercased().contains("arduino") {
                            Text("• Arduino")
                                .font(.caption)
                                .foregroundColor(.green)
                        } else if name.lowercased().contains("macbook") || name.lowercased().contains("iphone") {
                            Text("• Apple Device")
                                .font(.caption)
                                .foregroundColor(.gray)
                        } else {
                            Text("• Dispositivo BLE")
                                .font(.caption)
                                .foregroundColor(.cyan)
                        }
                    } else {
                        Text("• Sin nombre (Posible JDY-31)")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                }
                
                if isConnected {
                    Text("✓ Conectado")
                        .font(.caption)
                        .foregroundColor(.green)
                } else if isConnecting {
                    Text("Conectando...")
                        .font(.caption)
                        .foregroundColor(.orange)
                }
            }
            
            Spacer()
            
            // Botón de conexión
            if !isConnected && !isConnecting {
                Button(action: onConnect) {
                    Text("Conectar")
                        .font(.caption)
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.blue)
                        .cornerRadius(8)
                }
            } else if isConnecting {
                ProgressView()
                    .scaleEffect(0.8)
            } else {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
                    .font(.title3)
            }
        }
        .padding(.vertical, 8)
    }
    
    private var displayName: String {
        if let name = device.name, !name.isEmpty {
            return name
        } else {
            return "Dispositivo Bluetooth"
        }
    }
    
    private var deviceColor: Color {
        let name = device.name?.lowercased() ?? ""
        if name.contains("hc-") || name.contains("arduino") {
            return .blue
        } else if name.contains("esp") {
            return .purple
        } else if name.contains("sumo") || name.contains("robot") {
            return .green
        } else {
            return .gray
        }
    }
    
    private var deviceIcon: String {
        let name = device.name?.lowercased() ?? ""
        if name.contains("hc-") || name.contains("arduino") {
            return "cpu"
        } else if name.contains("esp") {
            return "wifi"
        } else if name.contains("sumo") || name.contains("robot") {
            return "gamecontroller"
        } else {
            return "antenna.radiowaves.left.and.right"
        }
    }
}

#Preview {
    DeviceListView(bluetoothManager: BluetoothManager())
}