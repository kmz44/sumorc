import SwiftUI

struct CustomizableComponent<Content: View>: View {
    let id: String
    @Binding var position: CGPoint
    @Binding var scale: Double
    @Binding var isHidden: Bool
    @Binding var isEditMode: Bool
    @Binding var selectedId: String?
    let content: Content
    
    // Estado temporal durante arrastre
    @State private var dragOffset: CGSize = .zero
    
    init(
        id: String,
        position: Binding<CGPoint>,
        scale: Binding<Double>,
        isHidden: Binding<Bool>,
        isEditMode: Binding<Bool>,
        selectedId: Binding<String?>,
        @ViewBuilder content: () -> Content
    ) {
        self.id = id
        self._position = position
        self._scale = scale
        self._isHidden = isHidden
        self._isEditMode = isEditMode
        self._selectedId = selectedId
        self.content = content()
    }
    
    var isSelected: Bool {
        selectedId == id
    }
    
    var body: some View {
        if !isHidden || isEditMode {

            GeometryReader { geometry in
                content
                    .allowsHitTesting(!isEditMode) // DESACTIVAR INTERACCIÓN DEL CONTENIDO EN MODO EDICIÓN
                    .background(isEditMode ? Color.white.opacity(0.01) : Color.clear) // FONDO INVISIBLE PARA ARRASTRAR
                    .scaleEffect(scale)
                    .opacity(isHidden ? 0.3 : 1.0)
                    .overlay(
                        isEditMode ?
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isSelected ? Color.green : Color.yellow, lineWidth: isSelected ? 4 : 2)
                            .scaleEffect(scale)
                        : nil
                    )
                    .position(x: position.x, y: position.y)
                    .gesture(
                        isEditMode ?
                        DragGesture()
                            .onChanged { value in
                                if selectedId != id { selectedId = id }
                                // Actualizar posición sin animación para evitar warnings y lag
                                var transaction = Transaction()
                                transaction.animation = nil
                                withTransaction(transaction) {
                                    position = value.location
                                }
                            }
                            .onEnded { value in
                                let w = geometry.size.width
                                let h = geometry.size.height
                                let safeMargin: CGFloat = 40
                                
                                position.x = min(max(value.location.x, safeMargin), w - safeMargin)
                                position.y = min(max(value.location.y, safeMargin), h - safeMargin)
                            }
                        : nil
                    )
                    .onTapGesture {
                        if isEditMode {
                            selectedId = id
                        }
                    }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .allowsHitTesting(!isHidden || isEditMode)
        }
    }
}

