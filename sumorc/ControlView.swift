import SwiftUI

struct ControlView: View {
    @ObservedObject var bluetoothManager: BluetoothManager
    @State private var currentSpeed: Double = 180
    @State private var isTurboMode = false
    @State private var joystickX: Double = 0
    @State private var joystickY: Double = 0
    @State private var controlMode: ControlMode = .buttons
    @State private var isJoystickActive = false
    @State private var lastJoystickCommand: Date = Date()
    @State private var showCompetitionMode = false
    
    // Optimización: Timer para debouncing de comandos
    @State private var commandTimer: Timer?
    private let commandDebounceInterval: TimeInterval = 0.05 // 50ms de debounce
    
    enum ControlMode: String, CaseIterable {
        case buttons = "Botones"
        case joystick = "Joystick"
    }
    
    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 20) {
                // Header con estado y modo
                VStack(spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Robot Control")
                                .font(.title2)
                                .fontWeight(.bold)
                            
                            HStack {
                                Circle()
                                    .fill(bluetoothManager.isConnected ? Color.green : Color.red)
                                    .frame(width: 8, height: 8)
                                
                                Text(bluetoothManager.isConnected ? "Conectado" : "Desconectado")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        Spacer()
                        
                        // Indicador de turbo
                        HStack(spacing: 8) {
                            Image(systemName: "bolt.fill")
                                .foregroundColor(isTurboMode ? .yellow : .gray.opacity(0.5))
                                .font(.title3)
                            
                            Text("TURBO")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(isTurboMode ? .yellow : .gray)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(isTurboMode ? Color.yellow.opacity(0.2) : Color.gray.opacity(0.1))
                        )
                    }
                    
                    // Selector de modo
                    Picker("Modo de Control", selection: $controlMode) {
                        ForEach(ControlMode.allCases, id: \.self) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    
                    // Botón Modo Competencia
                    Button(action: {
                        showCompetitionMode = true
                    }) {
                        HStack {
                            Image(systemName: "gamecontroller.fill")
                            Text("MODO COMPETENCIA")
                                .fontWeight(.bold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(12)
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                    }
                    .fullScreenCover(isPresented: $showCompetitionMode) {
                        CompetitionView(bluetoothManager: bluetoothManager)
                    }
                }
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(16)
                
                // Control según el modo seleccionado
                if controlMode == .buttons {
                    buttonControlView
                } else {
                    joystickControlView
                }
                
                // Control de velocidad
                speedControlView
                
                Spacer()
            }
            .padding()
            .disabled(!bluetoothManager.isConnected)
            .opacity(bluetoothManager.isConnected ? 1.0 : 0.6)
        }
        .onChange(of: joystickX) { _ in
            scheduleJoystickCommand()
        }
        .onChange(of: joystickY) { _ in
            scheduleJoystickCommand()
        }
    }
    
    // CORRECCIÓN: Enviar comandos directamente (BluetoothManager ya tiene throttling)
    // El debounce anterior causaba lag porque esperaba a que el usuario DETUVIERA el dedo
    private func scheduleJoystickCommand() {
        guard controlMode == .joystick && isJoystickActive else { return }
        sendJoystickCommand()
    }
    
    private var buttonControlView: some View {
        VStack(spacing: 20) {
            // Botón AVANZAR
            DirectionalButton(
                icon: "arrow.up",
                label: "AVANZAR",
                color: .green,
                action: { bluetoothManager.moveForward(fast: true) },
                slowAction: { bluetoothManager.moveForward(fast: false) }
            )
            
            HStack(spacing: 20) {
                // Botón IZQUIERDA
                DirectionalButton(
                    icon: "arrow.left",
                    label: "IZQUIERDA",
                    color: .blue,
                    action: { bluetoothManager.turnLeft(fast: true) },
                    slowAction: { bluetoothManager.turnLeft(fast: false) }
                )
                
                // Botón PARAR (centro)
                Button(action: {
                    bluetoothManager.stop()
                    HapticFeedback.impact(.medium)
                }) {
                    VStack(spacing: 8) {
                        Image(systemName: "stop.fill")
                            .font(.system(size: 30))
                        Text("PARAR")
                            .font(.caption)
                            .fontWeight(.bold)
                    }
                    .foregroundColor(.white)
                    .frame(width: 80, height: 80)
                    .background(
                        Circle()
                            .fill(Color.red)
                            .shadow(color: .red.opacity(0.3), radius: 8, x: 0, y: 4)
                    )
                }
                .scaleEffect(1.0)
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: UUID())
                
                // Botón DERECHA
                DirectionalButton(
                    icon: "arrow.right",
                    label: "DERECHA",
                    color: .blue,
                    action: { bluetoothManager.turnRight(fast: true) },
                    slowAction: { bluetoothManager.turnRight(fast: false) }
                )
            }
            
            // Botón RETROCEDER
            DirectionalButton(
                icon: "arrow.down",
                label: "RETROCEDER",
                color: .orange,
                action: { bluetoothManager.moveBackward(fast: true) },
                slowAction: { bluetoothManager.moveBackward(fast: false) }
            )
            
            // Botones de función
            HStack(spacing: 20) {
                FunctionButton(
                    icon: "bolt",
                    label: "TURBO",
                    color: isTurboMode ? .yellow : .gray,
                    isActive: isTurboMode
                ) {
                    bluetoothManager.toggleTurbo()
                    isTurboMode.toggle()
                    HapticFeedback.impact(.heavy)
                }
                
                FunctionButton(
                    icon: "gear",
                    label: "TEST",
                    color: .purple,
                    isActive: false
                ) {
                    bluetoothManager.testMotors()
                    HapticFeedback.impact(.medium)
                }
            }
        }
    }
    
    private var joystickControlView: some View {
        VStack(spacing: 20) {
            Text("Control Joystick")
                .font(.headline)
                .foregroundColor(.secondary)
            
            JoystickView(xValue: $joystickX, yValue: $joystickY)
                .onChange(of: joystickX) { newValue in
                    if abs(newValue) > 0.05 || abs(joystickY) > 0.05 {
                        isJoystickActive = true
                    } else {
                        isJoystickActive = false
                    }
                }
                .onChange(of: joystickY) { newValue in
                    if abs(joystickX) > 0.05 || abs(newValue) > 0.05 {
                        isJoystickActive = true
                    } else {
                        isJoystickActive = false
                    }
                }
            
            // Valores actuales
            HStack(spacing: 40) {
                VStack {
                    Text("X")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(Int(joystickX * 100))")
                        .font(.title3)
                        .fontWeight(.semibold)
                        .foregroundColor(.blue)
                        .font(.monospaced(.title3)())
                }
                
                VStack {
                    Text("Y")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(Int(joystickY * 100))")
                        .font(.title3)
                        .fontWeight(.semibold)
                        .foregroundColor(.green)
                        .font(.monospaced(.title3)())
                }
            }
            .padding()
            .background(Color(.tertiarySystemBackground))
            .cornerRadius(12)
        }
    }
    
    private var speedControlView: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Velocidad")
                    .font(.headline)
                
                Spacer()
                
                Text("\(Int(currentSpeed))")
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(.blue)
                    .font(.monospaced(.title3)())
            }
            
            HStack(spacing: 16) {
                Text("0")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Slider(value: $currentSpeed, in: 0...255, step: 1)
                    .accentColor(.blue)
                    .onChange(of: currentSpeed) { newValue in
                        bluetoothManager.setSpeed(Int(newValue))
                    }
                
                Text("255")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(16)
    }
    
    private func sendJoystickCommand() {
        // Throttling ya implementado en BluetoothManager, enviar directamente
        let x = Int(joystickX * 100)
        let y = Int(joystickY * 100)
        bluetoothManager.sendJoystickCommand(x: x, y: y)
        lastJoystickCommand = Date()
    }
}

struct DirectionalButton: View {
    let icon: String
    let label: String
    let color: Color
    let action: () -> Void
    let slowAction: () -> Void
    
    @State private var isPressed = false
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 28))
                Text(label)
                    .font(.caption)
                    .fontWeight(.bold)
            }
            .foregroundColor(.white)
            .frame(width: 100, height: 80)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [color.opacity(0.8), color]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: color.opacity(0.3), radius: isPressed ? 4 : 8, x: 0, y: isPressed ? 2 : 4)
            )
            .scaleEffect(isPressed ? 0.95 : 1.0)
        }
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.5)
                .onChanged { _ in
                    slowAction()
                    HapticFeedback.impact(.light)
                }
        )
        .pressEvents {
            withAnimation(.easeInOut(duration: 0.1)) {
                isPressed = true
            }
            HapticFeedback.impact(.light)
        } onRelease: {
            withAnimation(.easeInOut(duration: 0.1)) {
                isPressed = false
            }
        }
    }
}

struct FunctionButton: View {
    let icon: String
    let label: String
    let color: Color
    let isActive: Bool
    let action: () -> Void
    
    @State private var isPressed = false
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 24))
                Text(label)
                    .font(.caption)
                    .fontWeight(.bold)
            }
            .foregroundColor(isActive ? .black : .white)
            .frame(width: 80, height: 60)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(
                        isActive ?
                        LinearGradient(gradient: Gradient(colors: [color.opacity(0.3), color]), startPoint: .top, endPoint: .bottom) :
                        LinearGradient(gradient: Gradient(colors: [color.opacity(0.8), color]), startPoint: .top, endPoint: .bottom)
                    )
                    .shadow(color: color.opacity(0.3), radius: isPressed ? 2 : 6, x: 0, y: isPressed ? 1 : 3)
            )
            .scaleEffect(isPressed ? 0.95 : 1.0)
        }
        .pressEvents {
            withAnimation(.easeInOut(duration: 0.1)) {
                isPressed = true
            }
        } onRelease: {
            withAnimation(.easeInOut(duration: 0.1)) {
                isPressed = false
            }
        }
    }
}

// Extensión para detectar eventos de presión
extension View {
    func pressEvents(onPress: @escaping () -> Void, onRelease: @escaping () -> Void) -> some View {
        modifier(PressEventsModifier(onPress: onPress, onRelease: onRelease))
    }
}

struct PressEventsModifier: ViewModifier {
    let onPress: () -> Void
    let onRelease: () -> Void
    
    func body(content: Content) -> some View {
        content
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        onPress()
                    }
                    .onEnded { _ in
                        onRelease()
                    }
            )
    }
}

// Clase para feedback háptico
struct HapticFeedback {
    static func impact(_ intensity: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: intensity)
        generator.impactOccurred()
    }
}

#Preview {
    ControlView(bluetoothManager: BluetoothManager())
}