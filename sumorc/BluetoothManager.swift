import Foundation
import CoreBluetooth
import Combine

class BluetoothManager: NSObject, ObservableObject {
    @Published var discoveredDevices: [CBPeripheral] = []
    @Published var connectedDevice: CBPeripheral?
    @Published var isScanning = false
    @Published var isConnected = false
    @Published var connectionStatus = "Desconectado"
    @Published var bluetoothState: CBManagerState = .unknown
    
    private var centralManager: CBCentralManager!
    private var writeCharacteristic: CBCharacteristic?
    
    // SOLUCIÓN iOS: Buscar dispositivos conocidos del sistema
    private var knownPeripherals: [CBPeripheral] = []
    
    // UUIDs para JDY-31-SPP y otros módulos comunes
    private let serviceUUID = CBUUID(string: "FFE0") // UUID común para HC-05/HC-06
    private let characteristicUUID = CBUUID(string: "FFE1")
    
    // UUIDs adicionales para JDY-31-SPP (módulo específico)
    private let jdyServiceUUID = CBUUID(string: "6E400001-B5A3-F393-E0A9-E50E24DCCA9E") // Nordic UART Service
    private let jdyTxCharacteristicUUID = CBUUID(string: "6E400002-B5A3-F393-E0A9-E50E24DCCA9E") // TX
    private let jdyRxCharacteristicUUID = CBUUID(string: "6E400003-B5A3-F393-E0A9-E50E24DCCA9E") // RX
    
    // UUID alternativo para JDY-31-SPP
    private let jdyAlternativeServiceUUID = CBUUID(string: "0000FFF0-0000-1000-8000-00805F9B34FB")
    private let jdyAlternativeTxUUID = CBUUID(string: "0000FFF1-0000-1000-8000-00805F9B34FB")
    private let jdyAlternativeRxUUID = CBUUID(string: "0000FFF2-0000-1000-8000-00805F9B34FB")
    
    // Optimización: Control de frecuencia de comandos
    private var lastCommandTime: Date = Date(timeIntervalSince1970: 0)
    private let commandThrottleInterval: TimeInterval = 0.05 // 50ms mínimo entre comandos
    private var pendingDeviceUpdates: Set<CBPeripheral> = []
    private var deviceUpdateTimer: Timer?
    
    override init() {
        super.init()
        centralManager = CBCentralManager(delegate: self, queue: nil)
        
        // Timer para actualizar dispositivos en lotes (mejora rendimiento)
        deviceUpdateTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in
            self.flushPendingDeviceUpdates()
        }
    }
    
    private func flushPendingDeviceUpdates() {
        guard !pendingDeviceUpdates.isEmpty else { return }
        
        DispatchQueue.main.async {
            for device in self.pendingDeviceUpdates {
                if !self.discoveredDevices.contains(where: { $0.identifier == device.identifier }) {
                    self.discoveredDevices.append(device)
                }
            }
            self.pendingDeviceUpdates.removeAll()
        }
    }
    
    func startScanning() {
        guard centralManager.state == .poweredOn else { return }
        
        DispatchQueue.main.async {
            self.discoveredDevices.removeAll()
            self.isScanning = true
            self.connectionStatus = "Buscando JDY-31-SPP y dispositivos conocidos..."
        }
        
        pendingDeviceUpdates.removeAll()
        
        // SOLUCIÓN iOS: Primero buscar dispositivos ya conectados/conocidos por el sistema
        let targetServices = [
            serviceUUID,                    // FFE0 - HC-05/HC-06
            jdyServiceUUID,                // Nordic UART Service - JDY-31-SPP
            jdyAlternativeServiceUUID      // Servicio alternativo JDY-31-SPP
        ]
        
        // 1. Buscar dispositivos ya conectados (si aparece en configuración iOS)
        let connectedPeripherals = centralManager.retrieveConnectedPeripherals(withServices: targetServices)
        print("🔍 Dispositivos conectados encontrados: \(connectedPeripherals.count)")
        for peripheral in connectedPeripherals {
            print("   - \(peripheral.name ?? "Sin nombre") - \(peripheral.identifier)")
            addDeviceToList(peripheral)
        }
        
        // 2. Buscar dispositivos conocidos por el sistema (emparejados)
        let knownPeripheralUUIDs = UserDefaults.standard.object(forKey: "KnownJDYPeripherals") as? [String] ?? []
        if !knownPeripheralUUIDs.isEmpty {
            let uuids = knownPeripheralUUIDs.compactMap { UUID(uuidString: $0) }
            let knownPeripherals = centralManager.retrievePeripherals(withIdentifiers: uuids)
            print("🔍 Dispositivos conocidos encontrados: \(knownPeripherals.count)")
            for peripheral in knownPeripherals {
                print("   - \(peripheral.name ?? "Sin nombre") - \(peripheral.identifier)")
                addDeviceToList(peripheral)
            }
        }
        
        // 3. Escaneo tradicional para nuevos dispositivos
        let scanOptions: [String: Any] = [
            CBCentralManagerScanOptionAllowDuplicatesKey: true,
            CBCentralManagerScanOptionSolicitedServiceUUIDsKey: targetServices
        ]
        
        // Primero: Escaneo específico para servicios conocidos
        centralManager.scanForPeripherals(withServices: targetServices, options: scanOptions)
        
        // Después de 10 segundos: Escaneo general si no encuentra nada nuevo
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
            if self.isScanning && self.discoveredDevices.count <= connectedPeripherals.count {
                self.centralManager.stopScan()
                DispatchQueue.main.async {
                    self.connectionStatus = "Expandiendo búsqueda a todos los dispositivos BLE..."
                }
                self.centralManager.scanForPeripherals(withServices: nil, options: scanOptions)
            }
        }
        
        // Timeout total de 25 segundos
        DispatchQueue.main.asyncAfter(deadline: .now() + 25) {
            if self.isScanning {
                self.stopScanning()
            }
        }
    }
    
    // Función auxiliar para agregar dispositivos a la lista sin duplicados
    private func addDeviceToList(_ peripheral: CBPeripheral) {
        DispatchQueue.main.async {
            if !self.discoveredDevices.contains(where: { $0.identifier == peripheral.identifier }) {
                self.discoveredDevices.append(peripheral)
                
                // Guardar dispositivos JDY conocidos
                if let name = peripheral.name, name.lowercased().contains("jdy") {
                    var knownUUIDs = UserDefaults.standard.object(forKey: "KnownJDYPeripherals") as? [String] ?? []
                    let uuidString = peripheral.identifier.uuidString
                    if !knownUUIDs.contains(uuidString) {
                        knownUUIDs.append(uuidString)
                        UserDefaults.standard.set(knownUUIDs, forKey: "KnownJDYPeripherals")
                    }
                }
            }
        }
    }
    
    func stopScanning() {
        centralManager.stopScan()
        DispatchQueue.main.async {
            self.isScanning = false
            if !self.isConnected {
                if self.discoveredDevices.isEmpty {
                    self.connectionStatus = "No se encontraron dispositivos. Asegúrate de que tu dispositivo esté en modo emparejamiento."
                } else {
                    self.connectionStatus = "Escaneo terminado - \(self.discoveredDevices.count) dispositivos encontrados"
                }
            }
        }
        flushPendingDeviceUpdates()
    }
    
    // Función específica para encontrar JDY-31-SPP que aparece en configuración iPhone
    func searchKnownJDY() {
        guard centralManager.state == .poweredOn else { return }
        
        DispatchQueue.main.async {
            self.connectionStatus = "🔍 Buscando JDY-31-SPP de configuración iPhone..."
        }
        
        let allServices = [
            serviceUUID, jdyServiceUUID, jdyAlternativeServiceUUID,
            CBUUID(string: "1800"), // Generic Access
            CBUUID(string: "1801"), // Generic Attribute
            CBUUID(string: "180A"), // Device Information
            CBUUID(string: "180F")  // Battery Service
        ]
        
        // Buscar TODOS los dispositivos conocidos por servicios comunes
        let connectedPeripherals = centralManager.retrieveConnectedPeripherals(withServices: allServices)
        print("🔍 BÚSQUEDA COMPLETA - Dispositivos con servicios comunes: \(connectedPeripherals.count)")
        
        for peripheral in connectedPeripherals {
            print("   📱 Encontrado: \(peripheral.name ?? "Sin nombre") - \(peripheral.identifier)")
            addDeviceToList(peripheral)
        }
        
        // Buscar dispositivos conocidos guardados
        let knownUUIDs = UserDefaults.standard.object(forKey: "KnownJDYPeripherals") as? [String] ?? []
        if !knownUUIDs.isEmpty {
            let uuids = knownUUIDs.compactMap { UUID(uuidString: $0) }
            let knownPeripherals = centralManager.retrievePeripherals(withIdentifiers: uuids)
            print("🔍 Dispositivos JDY conocidos: \(knownPeripherals.count)")
            for peripheral in knownPeripherals {
                print("   📱 JDY conocido: \(peripheral.name ?? "Sin nombre") - \(peripheral.identifier)")
                addDeviceToList(peripheral)
            }
        }
        
        // Mensaje especial para el usuario
        DispatchQueue.main.async {
            if self.discoveredDevices.isEmpty {
                self.connectionStatus = "ℹ️ Si tu JDY-31-SPP aparece en Configuración iPhone, inténtalo conectar directamente"
            } else {
                self.connectionStatus = "✅ \(self.discoveredDevices.count) dispositivos encontrados de configuración iPhone"
            }
        }
        
        // Luego hacer escaneo normal para complementar
        let aggressiveOptions: [String: Any] = [
            CBCentralManagerScanOptionAllowDuplicatesKey: false  // Evitar duplicados en esta búsqueda
        ]
        
        centralManager.scanForPeripherals(withServices: nil, options: aggressiveOptions)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 15) {
            self.centralManager.stopScan()
            DispatchQueue.main.async {
                if self.discoveredDevices.isEmpty {
                    self.connectionStatus = "❌ JDY-31-SPP no encontrado. Verifica que esté encendido y en modo BLE"
                } else {
                    self.connectionStatus = "✅ \(self.discoveredDevices.count) dispositivos encontrados"
                }
            }
        }
    }
    
    // Función adicional para escaneo intensivo si no encuentra nada
    func intensiveSearch() {
        guard centralManager.state == .poweredOn else { return }
        
        DispatchQueue.main.async {
            self.connectionStatus = "🚀 Búsqueda SÚPER INTENSIVA - Buscando TODOS los dispositivos..."
        }
        
        // NOTA IMPORTANTE: Para JDY-31-SPP necesitas configurarlo en modo BLE primero
        print("⚠️ IMPORTANTE: JDY-31-SPP debe estar en modo BLE para iOS:")
        print("   1. Conecta JDY-31-SPP a PC/Android")
        print("   2. Envía comando: AT+BAUD4 (9600 bps)")
        print("   3. Envía comando: AT+TYPE0 (modo BLE)")
        print("   4. Envía comando: AT+RESET")
        print("   5. Luego podrá conectarse desde iOS")
        
        // Primero buscar dispositivos conocidos
        searchKnownJDY()
        
        // Después continuar con escaneo normal
        DispatchQueue.main.asyncAfter(deadline: .now() + 20) {
            if self.isScanning {
                self.stopScanning()
                DispatchQueue.main.async {
                    if self.discoveredDevices.isEmpty {
                        self.connectionStatus = "❌ JDY-31-SPP no encontrado. Verifica configuración BLE"
                    }
                }
            }
        }
    }
    
    func connect(to device: CBPeripheral) {
        DispatchQueue.main.async {
            self.connectedDevice = device
            self.connectionStatus = "Conectando a \(device.name ?? "Dispositivo")"
            self.isIntentionalDisconnect = false
        }
        centralManager.connect(device, options: nil)
    }
    
    // Auto-reconnect
    @Published var shouldAutoReconnect = true
    private var isIntentionalDisconnect = false
    
    func disconnect() {
        guard let device = connectedDevice else { return }
        isIntentionalDisconnect = true // Marcar como desconexión intencional
        centralManager.cancelPeripheralConnection(device)
        
        DispatchQueue.main.async {
            self.connectedDevice = nil
            self.isConnected = false
            self.connectionStatus = "Desconectado"
            self.writeCharacteristic = nil
        }
    }
    
    // ... (rest of sendCommand) ...
    
    func sendCommand(_ command: String) {
        // Throttling: evitar enviar comandos demasiado frecuentes
        let now = Date()
        guard now.timeIntervalSince(lastCommandTime) >= commandThrottleInterval else {
            return
        }
        lastCommandTime = now
        
        guard let characteristic = writeCharacteristic,
              let data = command.data(using: .utf8) else { return }
        
        connectedDevice?.writeValue(data, for: characteristic, type: .withoutResponse)
        // Reducir logging para mejorar rendimiento
        #if DEBUG
        print("Comando: \(command)")
        #endif
    }
    
    // Comandos específicos para el robot
    func moveForward(fast: Bool = true) {
        sendCommand(fast ? "A" : "a")
    }
    
    func moveBackward(fast: Bool = true) {
        sendCommand(fast ? "R" : "r")
    }
    
    func turnLeft(fast: Bool = true) {
        sendCommand(fast ? "I" : "i")
    }
    
    func turnRight(fast: Bool = true) {
        sendCommand(fast ? "D" : "d")
    }
    
    func stop() {
        sendCommand("P")
    }
    
    func toggleTurbo() {
        sendCommand("T")
    }
    
    func testMotors() {
        sendCommand("X")
    }
    
    func setSpeed(_ speed: Int) {
        let clampedSpeed = max(0, min(255, speed))
        sendCommand("V\(clampedSpeed)")
    }
    
    func sendJoystickCommand(x: Int, y: Int) {
        let clampedX = max(-100, min(100, x))
        let clampedY = max(-100, min(100, y))
        sendCommand("J\(String(format: "%03d", clampedX)),\(String(format: "%03d", clampedY))")
    }
}

// MARK: - CBCentralManagerDelegate
extension BluetoothManager: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        DispatchQueue.main.async {
            self.bluetoothState = central.state
            
            switch central.state {
            case .poweredOn:
                self.connectionStatus = "Bluetooth listo"
            case .poweredOff:
                self.connectionStatus = "Bluetooth desactivado"
            case .unauthorized:
                self.connectionStatus = "Bluetooth no autorizado"
            case .unsupported:
                self.connectionStatus = "Bluetooth no soportado"
            default:
                self.connectionStatus = "Estado Bluetooth desconocido"
            }
        }
    }
    
    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String : Any], rssi RSSI: NSNumber) {
        // Evitar duplicados inmediatos del mismo dispositivo
        if discoveredDevices.contains(where: { $0.identifier == peripheral.identifier }) {
            return
        }
        
        let deviceName = peripheral.name ?? 
                        (advertisementData[CBAdvertisementDataLocalNameKey] as? String) ?? 
                        "Dispositivo \(peripheral.identifier.uuidString.prefix(8))"
        
        let serviceUUIDs = advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID] ?? []
        let isConnectable = advertisementData[CBAdvertisementDataIsConnectable] as? Bool ?? true
        
        // IDENTIFICACIÓN ESPECÍFICA para JDY-31-SPP y dispositivos similares
        let isJDY31 = deviceName.lowercased().contains("jdy") || 
                     deviceName.lowercased().contains("spp") ||
                     deviceName.lowercased().contains("uart") ||
                     deviceName.lowercased().contains("esp32_sumorc") ||
                     serviceUUIDs.contains(jdyServiceUUID) ||
                     serviceUUIDs.contains(jdyAlternativeServiceUUID)
        
        // Filtrar dispositivos no relevantes (evitar spam de logs)
        let isRelevant = isJDY31 || 
                        deviceName.lowercased().contains("bluetooth") ||
                        deviceName.lowercased().contains("ble") ||
                        deviceName.lowercased().contains("hc-") ||
                        deviceName.lowercased().contains("esp") ||
                        deviceName.lowercased().contains("arduino") ||
                        !serviceUUIDs.isEmpty
        
        // Solo hacer log de dispositivos relevantes para reducir spam
        if isRelevant || isJDY31 {
            print("🔍 Dispositivo relevante detectado:")
            print("   Nombre: \(deviceName)")
            print("   RSSI: \(RSSI) dBm")
            print("   Conectible: \(isConnectable)")
            print("   Servicios: \(serviceUUIDs)")
            print("   UUID: \(peripheral.identifier)")
            if isJDY31 {
                print("   🎯 POSIBLE JDY-31-SPP DETECTADO!")
            }
            print("---")
        }
        
        // Criterios para agregar a la lista
        let minRSSI = isJDY31 ? -95 : -85  // Más estricto para dispositivos generales
        
        if isConnectable && RSSI.intValue > minRSSI && (isRelevant || isJDY31) {
            addDeviceToList(peripheral)
            let deviceType = isJDY31 ? " (JDY-31-SPP)" : ""
            print("✅ Agregado a lista: \(deviceName)\(deviceType)")
            
            // Actualización inmediata si es JDY-31-SPP
            if isJDY31 {
                DispatchQueue.main.async {
                    self.connectionStatus = "🎯 JDY-31-SPP encontrado: \(deviceName)"
                }
            }
        } else if isRelevant {
            print("❌ Rechazado: \(deviceName) (RSSI: \(RSSI) o criterios no cumplidos)")
        }
    }
    
    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        DispatchQueue.main.async {
            self.isConnected = true
            self.connectionStatus = "Conectado a \(peripheral.name ?? "Dispositivo")"
        }
        
        peripheral.delegate = self
        peripheral.discoverServices(nil) // Buscar TODOS los servicios
    }
    
    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        DispatchQueue.main.async {
            self.connectionStatus = "Error de conexión: \(error?.localizedDescription ?? "Desconocido")"
            self.connectedDevice = nil
            self.isConnected = false
        }
    }
    
    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        DispatchQueue.main.async {
            self.isConnected = false
            self.connectedDevice = nil
            self.writeCharacteristic = nil
            
            if !self.isIntentionalDisconnect && self.shouldAutoReconnect {
                self.connectionStatus = "Desconectado inesperadamente. Reconectando..."
                print("⚠️ Desconexión inesperada. Intentando reconectar a \(peripheral.name ?? "Dispositivo")...")
                
                // Intentar reconectar después de un breve retraso
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    self.connect(to: peripheral)
                }
            } else {
                self.connectionStatus = "Desconectado"
                self.isIntentionalDisconnect = false // Reset flag
            }
        }
    }
}

// MARK: - CBPeripheralDelegate
extension BluetoothManager: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let services = peripheral.services else { 
            DispatchQueue.main.async {
                self.connectionStatus = "❌ No se encontraron servicios en el dispositivo"
            }
            return 
        }
        
        print("🔍 Servicios encontrados en \(peripheral.name ?? "dispositivo"):")
        for service in services {
            print("   - Servicio: \(service.uuid)")
        }
        
        // PRIORIZAR servicios JDY-31-SPP conocidos
        let priorityServices = services.filter { service in
            service.uuid == jdyServiceUUID || 
            service.uuid == jdyAlternativeServiceUUID ||
            service.uuid == serviceUUID
        }
        
        let servicesToSearch = priorityServices.isEmpty ? services : priorityServices
        
        // Buscar características en servicios prioritarios primero
        for service in servicesToSearch {
            print("🔍 Explorando servicio: \(service.uuid)")
            peripheral.discoverCharacteristics(nil, for: service)
        }
    }
    
    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard let characteristics = service.characteristics else { return }
        
        print("🔍 Características en servicio \(service.uuid):")
        for characteristic in characteristics {
            print("   - \(characteristic.uuid): propiedades=\(characteristic.properties)")
        }
        
        // BUSCAR características específicas de JDY-31-SPP
        for characteristic in characteristics {
            let isJDYTx = characteristic.uuid == jdyTxCharacteristicUUID || 
                         characteristic.uuid == jdyAlternativeTxUUID
            let isJDYRx = characteristic.uuid == jdyRxCharacteristicUUID || 
                         characteristic.uuid == jdyAlternativeRxUUID
            let isStandardTx = characteristic.uuid == characteristicUUID
            
            // Priorizar características JDY-31-SPP
            if isJDYTx || (isStandardTx && service.uuid == serviceUUID) {
                if characteristic.properties.contains(.write) || characteristic.properties.contains(.writeWithoutResponse) {
                    DispatchQueue.main.async {
                        self.writeCharacteristic = characteristic
                        self.connectionStatus = "✅ JDY-31-SPP listo para comandos"
                    }
                    print("✅ Característica TX configurada: \(characteristic.uuid)")
                    return
                }
            }
            
            // Fallback: cualquier característica de escritura
            if characteristic.properties.contains(.write) || characteristic.properties.contains(.writeWithoutResponse) {
                if writeCharacteristic == nil {  // Solo si no hemos encontrado una mejor
                    DispatchQueue.main.async {
                        self.writeCharacteristic = characteristic
                        self.connectionStatus = "✓ Listo para enviar comandos"
                    }
                    print("✅ Característica de escritura encontrada: \(characteristic.uuid)")
                }
            }
        }
        
        // Si no se encontró ninguna característica de escritura
        if writeCharacteristic == nil {
            DispatchQueue.main.async {
                self.connectionStatus = "❌ No se encontró característica de escritura. Verifica que JDY-31-SPP esté en modo BLE."
            }
        }
    }
}