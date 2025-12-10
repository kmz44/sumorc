import SwiftUI

struct JoystickView: View {
    @Binding var xValue: Double // -1.0 a 1.0
    @Binding var yValue: Double // -1.0 a 1.0
    @State private var knobPosition: CGPoint = .zero
    @State private var isDragging = false
    
    // Optimización: Reducir frecuencia de actualizaciones
    @State private var lastUpdateTime: Date = Date()
    private let updateThrottleInterval: TimeInterval = 0.02 // 50fps máximo
    
    let knobSize: CGFloat = 60
    let baseSize: CGFloat = 200
    
    var body: some View {
        ZStack {
            // Base del joystick con gradiente
            Circle()
                .fill(
                    RadialGradient(
                        gradient: Gradient(colors: [
                            Color.gray.opacity(0.3),
                            Color.gray.opacity(0.6)
                        ]),
                        center: .center,
                        startRadius: 0,
                        endRadius: baseSize / 2
                    )
                )
                .frame(width: baseSize, height: baseSize)
                .overlay(
                    Circle()
                        .stroke(Color.gray.opacity(0.5), lineWidth: 2)
                )
                .shadow(color: .black.opacity(0.2), radius: 5, x: 0, y: 2)
            
            // Líneas de guía
            Path { path in
                // Línea horizontal
                path.move(to: CGPoint(x: 0, y: baseSize / 2))
                path.addLine(to: CGPoint(x: baseSize, y: baseSize / 2))
                
                // Línea vertical
                path.move(to: CGPoint(x: baseSize / 2, y: 0))
                path.addLine(to: CGPoint(x: baseSize / 2, y: baseSize))
            }
            .stroke(Color.gray.opacity(0.3), lineWidth: 1)
            .frame(width: baseSize, height: baseSize)
            
            // Círculos concéntricos para referencia
            ForEach([0.3, 0.6, 1.0], id: \.self) { scale in
                Circle()
                    .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                    .frame(width: baseSize * scale, height: baseSize * scale)
            }
            
            // Knob del joystick
            Circle()
                .fill(
                    RadialGradient(
                        gradient: Gradient(colors: [
                            Color.blue.opacity(0.8),
                            Color.blue,
                            Color.blue.opacity(0.6)
                        ]),
                        center: UnitPoint(x: 0.3, y: 0.3),
                        startRadius: 5,
                        endRadius: knobSize / 2
                    )
                )
                .frame(width: knobSize, height: knobSize)
                .overlay(
                    Circle()
                        .stroke(Color.white.opacity(0.5), lineWidth: 2)
                )
                .shadow(color: .black.opacity(0.3), radius: isDragging ? 8 : 4, x: 2, y: 2)
                .scaleEffect(isDragging ? 1.1 : 1.0)
                .position(
                    CGPoint(
                        x: baseSize / 2 + knobPosition.x,
                        y: baseSize / 2 + knobPosition.y
                    )
                )
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            // Optimización: Throttle de actualizaciones para mejor rendimiento
                            let now = Date()
                            guard now.timeIntervalSince(lastUpdateTime) >= updateThrottleInterval else {
                                return
                            }
                            lastUpdateTime = now
                            
                            isDragging = true
                            let center = CGPoint(x: baseSize / 2, y: baseSize / 2)
                            var newPosition = CGPoint(
                                x: value.location.x - center.x,
                                y: value.location.y - center.y
                            )
                            
                            // Limitar el movimiento dentro del círculo
                            let distance = sqrt(newPosition.x * newPosition.x + newPosition.y * newPosition.y)
                            let maxDistance = (baseSize - knobSize) / 2
                            
                            if distance > maxDistance {
                                let angle = atan2(newPosition.y, newPosition.x)
                                newPosition.x = cos(angle) * maxDistance
                                newPosition.y = sin(angle) * maxDistance
                            }
                            
                            knobPosition = newPosition
                            
                            // Calcular valores normalizados (-1.0 a 1.0)
                            xValue = Double(newPosition.x / maxDistance)
                            yValue = Double(-newPosition.y / maxDistance) // Invertir Y para que arriba sea positivo
                        }
                        .onEnded { _ in
                            isDragging = false
                            // Animar de vuelta al centro con menos rebote
                            withAnimation(.easeOut(duration: 0.3)) {
                                knobPosition = .zero
                                xValue = 0
                                yValue = 0
                            }
                        }
                )
            
            // Indicadores de dirección
            VStack {
                Text("▲")
                    .font(.title2)
                    .foregroundColor(.gray.opacity(0.6))
                Spacer()
                Text("▼")
                    .font(.title2)
                    .foregroundColor(.gray.opacity(0.6))
            }
            .frame(height: baseSize - 40)
            
            HStack {
                Text("◀")
                    .font(.title2)
                    .foregroundColor(.gray.opacity(0.6))
                Spacer()
                Text("▶")
                    .font(.title2)
                    .foregroundColor(.gray.opacity(0.6))
            }
            .frame(width: baseSize - 40)
        }
        .frame(width: baseSize, height: baseSize)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isDragging)
    }
}

// Vista de preview para el joystick
struct JoystickPreview: View {
    @State private var xValue: Double = 0
    @State private var yValue: Double = 0
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Joystick Control")
                .font(.title2)
                .fontWeight(.bold)
            
            JoystickView(xValue: $xValue, yValue: $yValue)
            
            VStack(spacing: 10) {
                Text("X: \(String(format: "%.2f", xValue))")
                    .font(.monospaced(.body)())
                    .foregroundColor(.blue)
                
                Text("Y: \(String(format: "%.2f", yValue))")
                    .font(.monospaced(.body)())
                    .foregroundColor(.green)
                
                Text("Comando: J\(String(format: "%03d", Int(xValue * 100))),\(String(format: "%03d", Int(yValue * 100)))")
                    .font(.monospaced(.caption)())
                    .foregroundColor(.gray)
                    .padding(.horizontal)
                    .padding(.vertical, 4)
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(4)
            }
        }
        .padding()
    }
}

#Preview {
    JoystickPreview()
}