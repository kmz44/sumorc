//
//  ContentView.swift
//  sumorc
//
//  Created by usr on 04/11/25.
//

import SwiftUI
import CoreData
import CoreBluetooth

struct ContentView: View {
    @StateObject private var bluetoothManager = BluetoothManager()
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // Tab de dispositivos Bluetooth
            DeviceListView(bluetoothManager: bluetoothManager)
                .tabItem {
                    Image(systemName: "wifi")
                    Text("Dispositivos")
                }
                .tag(0)
            
            // Tab de control del robot
            ControlView(bluetoothManager: bluetoothManager)
                .tabItem {
                    Image(systemName: "gamecontroller.fill")
                    Text("Control")
                }
                .tag(1)
            
            // Tab de configuración
            SettingsView(bluetoothManager: bluetoothManager)
                .tabItem {
                    Image(systemName: "gear")
                    Text("Configuración")
                }
                .tag(2)
        }
        .accentColor(.blue)
        .onChange(of: bluetoothManager.isConnected) { isConnected in
            // Cambiar automáticamente al tab de control cuando se conecte
            if isConnected && selectedTab == 0 {
                withAnimation(.easeInOut(duration: 0.3)) {
                    selectedTab = 1
                }
            }
        }
    }
}

struct SettingsView: View {
    @ObservedObject var bluetoothManager: BluetoothManager
    @State private var showingInfo = false
    
    var body: some View {
        NavigationView {
            List {
                Section(header: Text("Información del Robot")) {
                    InfoRow(title: "Estado", value: bluetoothManager.connectionStatus)
                    
                    if let device = bluetoothManager.connectedDevice {
                        InfoRow(title: "Dispositivo", value: device.name ?? "Desconocido")
                        InfoRow(title: "ID", value: String(device.identifier.uuidString.prefix(8)))
                    }
                }
                
                Section(header: Text("Comandos Disponibles")) {
                    VStack(alignment: .leading, spacing: 8) {
                        CommandRow(command: "A/a", description: "Avanzar (rápido/lento)")
                        CommandRow(command: "R/r", description: "Retroceder (rápido/lento)")
                        CommandRow(command: "I/i", description: "Izquierda (rápido/lento)")
                        CommandRow(command: "D/d", description: "Derecha (rápido/lento)")
                        CommandRow(command: "P", description: "Parar")
                        CommandRow(command: "T", description: "Toggle Turbo")
                        CommandRow(command: "X", description: "Test de motores")
                        CommandRow(command: "Jxxx,yyy", description: "Control joystick")
                        CommandRow(command: "Vxxx", description: "Velocidad (0-255)")
                    }
                    .padding(.vertical, 4)
                }
                
                Section(header: Text("Acerca de")) {
                    Button(action: { showingInfo = true }) {
                        HStack {
                            Image(systemName: "info.circle")
                            Text("Información de la app")
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .foregroundColor(.primary)
                }
                
                Section(header: Text("Acciones")) {
                    if bluetoothManager.isConnected {
                        Button(action: {
                            bluetoothManager.disconnect()
                        }) {
                            HStack {
                                Image(systemName: "wifi.slash")
                                    .foregroundColor(.red)
                                Text("Desconectar dispositivo")
                                    .foregroundColor(.red)
                            }
                        }
                    }
                    
                    Button(action: {
                        bluetoothManager.startScanning()
                    }) {
                        HStack {
                            Image(systemName: "arrow.clockwise")
                                .foregroundColor(.blue)
                            Text("Buscar dispositivos")
                                .foregroundColor(.blue)
                        }
                    }
                }
            }
            .navigationTitle("Configuración")
            .sheet(isPresented: $showingInfo) {
                InfoView()
            }
        }
    }
}

struct InfoRow: View {
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Text(title)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
        }
    }
}

struct CommandRow: View {
    let command: String
    let description: String
    
    var body: some View {
        HStack {
            Text(command)
                .font(.monospaced(.caption)())
                .foregroundColor(.blue)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(Color.blue.opacity(0.1))
                .cornerRadius(4)
                .frame(width: 80, alignment: .leading)
            
            Text(description)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

struct InfoView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                Image(systemName: "gamecontroller.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.blue)
                
                VStack(spacing: 16) {
                    Text("Sumo RC Controller")
                        .font(.title)
                        .fontWeight(.bold)
                    
                    Text("Aplicación de control para robots Sumo RC")
                        .font(.headline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                
                VStack(spacing: 20) {
                    FeatureRow(icon: "wifi", title: "Conexión Bluetooth", description: "Conecta con cualquier dispositivo HC-05/HC-06")
                    FeatureRow(icon: "gamecontroller", title: "Control Dual", description: "Botones direccionales y joystick virtual")
                    FeatureRow(icon: "bolt", title: "Modo Turbo", description: "Control de velocidad avanzado")
                    FeatureRow(icon: "gear", title: "Test de Motores", description: "Diagnóstico completo del robot")
                }
                
                Spacer()
                
                Text("Compatible con Arduino Nano + TB6612FNG")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding()
            .navigationTitle("Información")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cerrar") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.blue)
                .frame(width: 30)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
    }
}

#Preview {
    ContentView()
}
