import SwiftUI

struct CompetitionView: View {
    @ObservedObject var bluetoothManager: BluetoothManager
    @State private var isEditMode = false
    @State private var selectedId: String? = nil
    
    // Estado del Joystick
    @State private var joystickX: Double = 0
    @State private var joystickY: Double = 0
    
    // ---- ESTADO PERSISTENTE DE COMPONENTES (v4 - Cluster Compacto Seguro) ----
    // Coordenadas seguras (100-300) para garantizar visibilidad en cualquier pantalla
    
    // Joystick
    @AppStorage("joy_pos_x_v4") private var joyPosX: Double = 100
    @AppStorage("joy_pos_y_v4") private var joyPosY: Double = 100
    @AppStorage("joy_scale_v4") private var joyScale: Double = 1.0
    @AppStorage("joy_hidden_v4") private var joyHidden: Bool = false
    
    // Botones (Grid compacto a la derecha del joystick)
    // Stop
    @AppStorage("btn_stop_pos_x_v4") private var btnStopPosX: Double = 250
    @AppStorage("btn_stop_pos_y_v4") private var btnStopPosY: Double = 100
    @AppStorage("btn_stop_scale_v4") private var btnStopScale: Double = 1.0
    @AppStorage("btn_stop_hidden_v4") private var btnStopHidden: Bool = false
    
    // Turbo
    @AppStorage("btn_turbo_pos_x_v4") private var btnTurboPosX: Double = 320
    @AppStorage("btn_turbo_pos_y_v4") private var btnTurboPosY: Double = 100
    @AppStorage("btn_turbo_scale_v4") private var btnTurboScale: Double = 1.0
    @AppStorage("btn_turbo_hidden_v4") private var btnTurboHidden: Bool = false
    
    // Flechas
    @AppStorage("btn_up_pos_x_v4") private var btnUpPosX: Double = 250
    @AppStorage("btn_up_pos_y_v4") private var btnUpPosY: Double = 170
    @AppStorage("btn_up_scale_v4") private var btnUpScale: Double = 1.0
    @AppStorage("btn_up_hidden_v4") private var btnUpHidden: Bool = false
    
    @AppStorage("btn_down_pos_x_v4") private var btnDownPosX: Double = 250
    @AppStorage("btn_down_pos_y_v4") private var btnDownPosY: Double = 240
    @AppStorage("btn_down_scale_v4") private var btnDownScale: Double = 1.0
    @AppStorage("btn_down_hidden_v4") private var btnDownHidden: Bool = false
    
    @AppStorage("btn_left_pos_x_v4") private var btnLeftPosX: Double = 180
    @AppStorage("btn_left_pos_y_v4") private var btnLeftPosY: Double = 240
    @AppStorage("btn_left_scale_v4") private var btnLeftScale: Double = 1.0
    @AppStorage("btn_left_hidden_v4") private var btnLeftHidden: Bool = false
    
    @AppStorage("btn_right_pos_x_v4") private var btnRightPosX: Double = 320
    @AppStorage("btn_right_pos_y_v4") private var btnRightPosY: Double = 240
    @AppStorage("btn_right_scale_v4") private var btnRightScale: Double = 1.0
    @AppStorage("btn_right_hidden_v4") private var btnRightHidden: Bool = false

    var body: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)
            
            if isEditMode {
                GridBackground()
            }
            
            // ---- COMPONENTES ----
            
            // Joystick
            CustomizableComponent(
                id: "joystick",
                position: Binding(get: { CGPoint(x: joyPosX, y: joyPosY) }, set: { joyPosX = $0.x; joyPosY = $0.y }),
                scale: $joyScale,
                isHidden: $joyHidden,
                isEditMode: $isEditMode,
                selectedId: $selectedId
            ) {
                JoystickView(xValue: $joystickX, yValue: $joystickY)
                    .frame(width: 200, height: 200)
            }
            .onChange(of: joystickX) { _ in sendJoystick() }
            .onChange(of: joystickY) { _ in sendJoystick() }
            
            // Botón Avanzar
            CustomizableComponent(
                id: "btn_up",
                position: Binding(get: { CGPoint(x: btnUpPosX, y: btnUpPosY) }, set: { btnUpPosX = $0.x; btnUpPosY = $0.y }),
                scale: $btnUpScale,
                isHidden: $btnUpHidden,
                isEditMode: $isEditMode,
                selectedId: $selectedId
            ) {
                CompetitionButton(icon: "arrow.up.square.fill", color: .blue) {
                    bluetoothManager.moveForward()
                } onRelease: {
                    bluetoothManager.stop()
                }
            }
            
            // Botón Retroceder
            CustomizableComponent(
                id: "btn_down",
                position: Binding(get: { CGPoint(x: btnDownPosX, y: btnDownPosY) }, set: { btnDownPosX = $0.x; btnDownPosY = $0.y }),
                scale: $btnDownScale,
                isHidden: $btnDownHidden,
                isEditMode: $isEditMode,
                selectedId: $selectedId
            ) {
                CompetitionButton(icon: "arrow.down.square.fill", color: .orange) {
                    bluetoothManager.moveBackward()
                } onRelease: {
                    bluetoothManager.stop()
                }
            }
            
            // Botón Izquierda
            CustomizableComponent(
                id: "btn_left",
                position: Binding(get: { CGPoint(x: btnLeftPosX, y: btnLeftPosY) }, set: { btnLeftPosX = $0.x; btnLeftPosY = $0.y }),
                scale: $btnLeftScale,
                isHidden: $btnLeftHidden,
                isEditMode: $isEditMode,
                selectedId: $selectedId
            ) {
                CompetitionButton(icon: "arrow.left.square.fill", color: .blue) {
                    bluetoothManager.turnLeft()
                } onRelease: {
                    bluetoothManager.stop()
                }
            }
            
            // Botón Derecha
            CustomizableComponent(
                id: "btn_right",
                position: Binding(get: { CGPoint(x: btnRightPosX, y: btnRightPosY) }, set: { btnRightPosX = $0.x; btnRightPosY = $0.y }),
                scale: $btnRightScale,
                isHidden: $btnRightHidden,
                isEditMode: $isEditMode,
                selectedId: $selectedId
            ) {
                CompetitionButton(icon: "arrow.right.square.fill", color: .blue) {
                    bluetoothManager.turnRight()
                } onRelease: {
                    bluetoothManager.stop()
                }
            }
            
            // Botón Stop (Central)
            CustomizableComponent(
                id: "btn_stop",
                position: Binding(get: { CGPoint(x: btnStopPosX, y: btnStopPosY) }, set: { btnStopPosX = $0.x; btnStopPosY = $0.y }),
                scale: $btnStopScale,
                isHidden: $btnStopHidden,
                isEditMode: $isEditMode,
                selectedId: $selectedId
            ) {
                Button(action: {
                    bluetoothManager.stop()
                    HapticFeedback.impact(.heavy)
                }) {
                    Image(systemName: "stop.circle.fill")
                        .resizable()
                        .frame(width: 60, height: 60)
                        .foregroundColor(.red)
                        .background(Circle().fill(Color.white))
                }
            }
            
            // Botón Turbo
            CustomizableComponent(
                id: "btn_turbo",
                position: Binding(get: { CGPoint(x: btnTurboPosX, y: btnTurboPosY) }, set: { btnTurboPosX = $0.x; btnTurboPosY = $0.y }),
                scale: $btnTurboScale,
                isHidden: $btnTurboHidden,
                isEditMode: $isEditMode,
                selectedId: $selectedId
            ) {
                Button(action: {
                    bluetoothManager.toggleTurbo()
                    HapticFeedback.impact(.medium)
                }) {
                    Image(systemName: "bolt.circle.fill")
                        .resizable()
                        .frame(width: 50, height: 50)
                        .foregroundColor(.yellow)
                        .background(Circle().fill(Color.black))
                }
            }
            
            // ---- INTERFAZ DE EDICIÓN ----
            
            VStack {
                // Barra superior
                HStack {
                    // Botón Salir
                    Button(action: {
                        // Reset orientation on exit
                        AppDelegate.orientationLock = .portrait
                        UIDevice.current.setValue(UIInterfaceOrientation.portrait.rawValue, forKey: "orientation")
                        UIApplication.shared.windows.first?.rootViewController?.dismiss(animated: true)
                    }) {
                        Image(systemName: "xmark")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding(10)
                            .background(Color.black.opacity(0.5))
                            .clipShape(Circle())
                    }
                    
                    Spacer()
                    
                    // Botón Reset (Solo en modo edición)
                    if isEditMode {
                        Button(action: {
                            resetLayout()
                        }) {
                            Text("Reset Layout")
                                .font(.caption)
                                .padding(8)
                                .background(Color.red.opacity(0.7))
                                .foregroundColor(.white)
                                .cornerRadius(8)
                        }
                    }
                    
                    // Botón Editar/Guardar
                    Button(action: {
                        withAnimation {
                            isEditMode.toggle()
                            if !isEditMode { selectedId = nil }
                        }
                    }) {
                        HStack {
                            Image(systemName: isEditMode ? "checkmark.circle.fill" : "gearshape.fill")
                            Text(isEditMode ? "Guardar" : "Editar")
                        }
                        .padding(8)
                        .background(isEditMode ? Color.green : Color.gray.opacity(0.5))
                        .foregroundColor(.white)
                        .cornerRadius(20)
                    }
                }
                .padding()
                
                Spacer()

                
                // Barra de herramientas de edición (Solo visible en modo edición)
                if isEditMode {
                    VStack {
                        if let selected = selectedId {
                            HStack {
                                Text("Tamaño:")
                                    .foregroundColor(.white)
                                Slider(value: bindingForScale(id: selected), in: 0.5...2.0)
                                    .accentColor(.yellow)
                                
                                Divider().frame(height: 20)
                                
                                Toggle("Visible", isOn: bindingForHidden(id: selected).not)
                                    .toggleStyle(SwitchToggleStyle(tint: .green))
                                    .foregroundColor(.white)
                            }
                            .padding()
                            .background(Color.black.opacity(0.8))
                            .cornerRadius(15)
                            .padding()
                        } else {
                            Text("Toca un control para editarlo")
                                .foregroundColor(.white)
                                .padding()
                                .background(Color.black.opacity(0.6))
                                .cornerRadius(10)
                                .padding()
                        }
                    }
                    .transition(.move(edge: .bottom))
                }
            }
            
            // Botón Cerrar (Arriba Izquierda) - Eliminado porque ya está en la barra superior
        }
        .statusBar(hidden: true)
        .onAppear {
            // FORZAR LANDSCAPE
            AppDelegate.orientationLock = .landscape
            UIDevice.current.setValue(UIInterfaceOrientation.landscapeRight.rawValue, forKey: "orientation")
            UIViewController.attemptRotationToDeviceOrientation()
        }
    }
    
    func resetLayout() {
        withAnimation {
            // Resetear a cluster compacto (Grid seguro)
            joyPosX = 100; joyPosY = 100; joyScale = 1.0; joyHidden = false
            
            btnStopPosX = 250; btnStopPosY = 100; btnStopScale = 1.0; btnStopHidden = false
            btnTurboPosX = 320; btnTurboPosY = 100; btnTurboScale = 1.0; btnTurboHidden = false
            
            btnUpPosX = 250; btnUpPosY = 170; btnUpScale = 1.0; btnUpHidden = false
            btnDownPosX = 250; btnDownPosY = 240; btnDownScale = 1.0; btnDownHidden = false
            btnLeftPosX = 180; btnLeftPosY = 240; btnLeftScale = 1.0; btnLeftHidden = false
            btnRightPosX = 320; btnRightPosY = 240; btnRightScale = 1.0; btnRightHidden = false
        }
    }
    
    // Helpers para bindings dinámicos
    func bindingForScale(id: String) -> Binding<Double> {
        switch id {
        case "joystick": return $joyScale
        case "btn_up": return $btnUpScale
        case "btn_down": return $btnDownScale
        case "btn_left": return $btnLeftScale
        case "btn_right": return $btnRightScale
        case "btn_stop": return $btnStopScale
        case "btn_turbo": return $btnTurboScale
        default: return .constant(1.0)
        }
    }
    
    func bindingForHidden(id: String) -> Binding<Bool> {
        switch id {
        case "joystick": return $joyHidden
        case "btn_up": return $btnUpHidden
        case "btn_down": return $btnDownHidden
        case "btn_left": return $btnLeftHidden
        case "btn_right": return $btnRightHidden
        case "btn_stop": return $btnStopHidden
        case "btn_turbo": return $btnTurboHidden
        default: return .constant(false)
        }
    }
    
    func sendJoystick() {
        let x = Int(joystickX * 100)
        let y = Int(joystickY * 100)
        bluetoothManager.sendJoystickCommand(x: x, y: y)
    }
}

struct CompetitionButton: View {
    let icon: String
    let color: Color
    let onPress: () -> Void
    let onRelease: () -> Void
    
    var body: some View {
        Button(action: {}) {
            Image(systemName: icon)
                .resizable()
                .frame(width: 60, height: 60)
                .foregroundColor(color)
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in onPress() }
                .onEnded { _ in onRelease() }
        )
    }
}

extension Binding where Value == Bool {
    var not: Binding<Bool> {
        Binding<Bool>(
            get: { !self.wrappedValue },
            set: { self.wrappedValue = !$0 }
        )
    }
}

struct GridBackground: View {
    var body: some View {
        GeometryReader { geometry in
            Path { path in
                let width = geometry.size.width
                let height = geometry.size.height
                let spacing: CGFloat = 40
                
                for x in stride(from: 0, to: width, by: spacing) {
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: height))
                }
                
                for y in stride(from: 0, to: height, by: spacing) {
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: width, y: y))
                }
            }
            .stroke(Color.gray.opacity(0.3), lineWidth: 1)
        }
    }
}

// Soporte para bloquear orientación
class AppDelegate: NSObject, UIApplicationDelegate {
    static var orientationLock = UIInterfaceOrientationMask.portrait
    
    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        return AppDelegate.orientationLock
    }
}

