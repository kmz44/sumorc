/*
 * =============================================
 * ROBOT SOCCER RC - CONTROL BLUETOOTH COMPETICION
 * =============================================
 * Placa: Ingeniero Maker con Arduino Nano
 * Driver: TB6612FNG (1.2A nominal, 3A pico)
 * Bluetooth: HC-06 / JDY-31-SPP
 * 
 * PROTOCOLO DE COMANDOS:
 * 
 * MODO SIMPLE (Botones):
 * A/a = Avanzar (rápido/lento)
 * R/r = Retroceder (rápido/lento)
 * I/i = Izquierda (rápido/lento)
 * D/d = Derecha (rápido/lento)
 * P/p = Parar
 * T/t = Turbo ON/OFF
 * X/x = Test de motores
 * 
 * NUEVOS COMANDOS PARA TESTING (Monitor Bluetooth):
 * Z/z = Avanzar Test
 * S/s = Retroceder Test
 * Q/q = Izquierda Test
 * E/e = Derecha Test
 * W/w = Parar Test
 * F/f = Test Rápido Motores
 * G/g = Mostrar Estado
 * H/h = Ayuda (muestra comandos disponibles)
 * 
 * MODO JOYSTICK (Control proporcional):
 * Formato: "Jxxx,yyy" donde xxx = X (-100 a 100), yyy = Y (-100 a 100)
 * Ejemplo: "J050,100" = X=50, Y=100 (avanzar girando derecha)
 * 
 * MODO VELOCIDAD (Control PWM directo):
 * Formato: "Vxxx" donde xxx = velocidad (0-255)
 * Ejemplo: "V200" = velocidad 200
 * 
 * MODO TURBO:
 * T = Toggle turbo ON/OFF
 * 
 * PINES TB6612FNG:
 * Motor A: PWMA=D5, AIN1=D4, AIN2=D9
 * Motor B: PWMB=D6, BIN1=D7, BIN2=D8
 * =============================================
 */

// --- PINES TB6612FNG ---
#define PWMA 5   // D5 - PWM velocidad Motor A (Izquierdo)
#define AIN1 4   // D4 - Dirección Motor A
#define AIN2 9   // D9 - Dirección Motor A

#define PWMB 6   // D6 - PWM velocidad Motor B (Derecho)
#define BIN1 7   // D7 - Dirección Motor B
#define BIN2 8   // D8 - Dirección Motor B

// --- VELOCIDADES ---
int velocidadMaxima = 255;     // Velocidad máxima (100%)
int velocidadAlta = 220;       // Velocidad alta (86%)
int velocidadMedia = 180;      // Velocidad media (70%)
int velocidadBaja = 120;       // Velocidad baja (47%)
int velocidadActual = 180;     // Velocidad actual configurable

// --- VARIABLES GLOBALES ---
char comando;
String bufferComando = "";     // Buffer para comandos complejos (joystick, velocidad)
unsigned long ultimoComando = 0;
const int TIMEOUT_STOP = 1500; // Detener tras 1.5 seg sin comandos (seguridad)

// --- MODO TURBO ---
bool modoTurbo = false;
int multiplicadorTurbo = 255;  // Velocidad en modo turbo

// --- ACELERACION SUAVE ---
int velocidadMotorA = 0;       // Velocidad actual motor A
int velocidadMotorB = 0;       // Velocidad actual motor B
int velocidadObjetivoA = 0;    // Velocidad objetivo motor A
int velocidadObjetivoB = 0;    // Velocidad objetivo motor B
const int ACELERACION = 15;    // Incremento por ciclo (ajustable)

// --- JOYSTICK ---
int joystickX = 0;             // Eje X del joystick (-100 a 100)
int joystickY = 0;             // Eje Y del joystick (-100 a 100)

void setup() {
  // Configurar pines como salida
  pinMode(AIN1, OUTPUT);
  pinMode(AIN2, OUTPUT);
  pinMode(PWMA, OUTPUT);
  pinMode(BIN1, OUTPUT);
  pinMode(BIN2, OUTPUT);
  pinMode(PWMB, OUTPUT);
  
  // Inicializar motores detenidos
  detenerMotores();
  
  // Iniciar Serial para Bluetooth (9600 por defecto HC-05/HC-06/JDY-31)
  Serial.begin(9600);
  
  delay(100);
  Serial.println("ROBOT SUMO RC - LISTO");
  Serial.println("Envía 'H' para ver comandos disponibles");
}

void loop() {
  // Leer comando Bluetooth
  if (Serial.available() > 0) {
    comando = Serial.read();
    
    // Construir comando complejo (Joystick o Velocidad)
    if (comando == 'J' || comando == 'V') {
      bufferComando = comando;
      while (Serial.available() > 0) {
        char c = Serial.read();
        if (c == '\n' || c == '\r') break;
        bufferComando += c;
      }
      procesarComandoComplejo(bufferComando);
      bufferComando = "";
    }
    // Comandos simples (botones y test)
    else if (comando != '\n' && comando != '\r') {
      procesarComando(comando);
    }
    
    ultimoComando = millis();
  }
  
  // Aplicar aceleración suave
  aplicarAceleracionSuave();
  
  // Auto-stop de seguridad si no hay comandos
  if (millis() - ultimoComando > TIMEOUT_STOP && ultimoComando != 0) {
    detenerMotoresSuave();
    ultimoComando = 0;
  }
}

// =============================================
// PROCESAMIENTO DE COMANDOS
// =============================================

void procesarComando(char cmd) {
  int vel = modoTurbo ? multiplicadorTurbo : velocidadActual;
  
  switch (cmd) {
    // COMANDOS ORIGINALES (App)
    // AVANZAR
    case 'A':
      avanzar(velocidadAlta);
      break;
      
    case 'a':
      avanzar(velocidadBaja);
      break;
    
    // RETROCEDER
    case 'R':
      retroceder(velocidadAlta);
      break;
      
    case 'r':
      retroceder(velocidadBaja);
      break;
    
    // IZQUIERDA
    case 'I':
      girarIzquierda(velocidadAlta);
      break;
      
    case 'i':
      girarIzquierda(velocidadBaja);
      break;
    
    // DERECHA
    case 'D':
      girarDerecha(velocidadAlta);
      break;
      
    case 'd':
      girarDerecha(velocidadBaja);
      break;
    
    // PARAR
    case 'P':
    case 'p':
      detenerMotoresSuave();
      break;
    
    // TURBO TOGGLE
    case 'T':
    case 't':
      modoTurbo = !modoTurbo;
      Serial.print("Turbo: ");
      Serial.println(modoTurbo ? "ON" : "OFF");
      break;
    
    // TEST MOTORES
    case 'X':
    case 'x':
      testMotores();
      break;
    
    // =============================================
    // NUEVOS COMANDOS PARA TESTING (Monitor Bluetooth)
    // =============================================
    
    // AVANZAR TEST (como comando A pero con feedback)
    case 'Z':
      Serial.println("AVANZAR");
      velocidadObjetivoA = velocidadMedia;
      velocidadObjetivoB = velocidadMedia;
      digitalWrite(AIN1, HIGH);
      digitalWrite(AIN2, LOW);
      digitalWrite(BIN1, HIGH);
      digitalWrite(BIN2, LOW);
      break;
      
    case 'z':
      Serial.println("avanzar lento");
      velocidadObjetivoA = velocidadBaja;
      velocidadObjetivoB = velocidadBaja;
      digitalWrite(AIN1, HIGH);
      digitalWrite(AIN2, LOW);
      digitalWrite(BIN1, HIGH);
      digitalWrite(BIN2, LOW);
      break;
    
    // RETROCEDER TEST (como comando R pero con feedback)
    case 'S':
      Serial.println("RETROCEDER");
      velocidadObjetivoA = velocidadMedia;
      velocidadObjetivoB = velocidadMedia;
      digitalWrite(AIN1, LOW);
      digitalWrite(AIN2, HIGH);
      digitalWrite(BIN1, LOW);
      digitalWrite(BIN2, HIGH);
      break;
      
    case 's':
      Serial.println("retroceder lento");
      velocidadObjetivoA = velocidadBaja;
      velocidadObjetivoB = velocidadBaja;
      digitalWrite(AIN1, LOW);
      digitalWrite(AIN2, HIGH);
      digitalWrite(BIN1, LOW);
      digitalWrite(BIN2, HIGH);
      break;
    
    // IZQUIERDA TEST (como comando I pero con feedback)
    case 'Q':
      Serial.println("IZQUIERDA");
      velocidadObjetivoA = velocidadMedia;
      velocidadObjetivoB = velocidadMedia;
      digitalWrite(AIN1, LOW);
      digitalWrite(AIN2, HIGH);
      digitalWrite(BIN1, HIGH);
      digitalWrite(BIN2, LOW);
      break;
      
    case 'q':
      Serial.println("izquierda lento");
      velocidadObjetivoA = velocidadBaja;
      velocidadObjetivoB = velocidadBaja;
      digitalWrite(AIN1, LOW);
      digitalWrite(AIN2, HIGH);
      digitalWrite(BIN1, HIGH);
      digitalWrite(BIN2, LOW);
      break;
    
    // DERECHA TEST (como comando D pero con feedback)
    case 'E':
      Serial.println("DERECHA");
      velocidadObjetivoA = velocidadMedia;
      velocidadObjetivoB = velocidadMedia;
      digitalWrite(AIN1, HIGH);
      digitalWrite(AIN2, LOW);
      digitalWrite(BIN1, LOW);
      digitalWrite(BIN2, HIGH);
      break;
      
    case 'e':
      Serial.println("derecha lento");
      velocidadObjetivoA = velocidadBaja;
      velocidadObjetivoB = velocidadBaja;
      digitalWrite(AIN1, HIGH);
      digitalWrite(AIN2, LOW);
      digitalWrite(BIN1, LOW);
      digitalWrite(BIN2, HIGH);
      break;
    
    // PARAR TEST (como comando P pero con feedback)
    case 'W':
    case 'w':
      Serial.println("PARAR");
      detenerMotoresSuave();
      break;
    
    // TEST RAPIDO MOTORES
    case 'F':
    case 'f':
      Serial.println("Test rápido motores...");
      testRapidoMotores();
      break;
    
    // MOSTRAR ESTADO
    case 'G':
    case 'g':
      mostrarEstado();
      break;
    
    // AYUDA
    case 'H':
    case 'h':
      mostrarAyuda();
      break;
    
    default:
      // Comando no reconocido
      Serial.print("Comando no reconocido: ");
      Serial.println(cmd);
      Serial.println("Envía 'H' para ver ayuda");
      break;
  }
}

// =============================================
// PROCESAMIENTO DE COMANDOS COMPLEJOS
// =============================================

void procesarComandoComplejo(String cmd) {
  // Comando JOYSTICK: "Jxxx,yyy"
  if (cmd.startsWith("J")) {
    int comaPos = cmd.indexOf(',');
    if (comaPos > 0) {
      joystickX = cmd.substring(1, comaPos).toInt();
      joystickY = cmd.substring(comaPos + 1).toInt();
      
      // Limitar rango -100 a 100
      joystickX = constrain(joystickX, -100, 100);
      joystickY = constrain(joystickY, -100, 100);
      
      Serial.print("Joystick X:");
      Serial.print(joystickX);
      Serial.print(" Y:");
      Serial.println(joystickY);
      
      aplicarJoystick(joystickX, joystickY);
    }
  }
  
  // Comando VELOCIDAD: "Vxxx"
  else if (cmd.startsWith("V")) {
    int vel = cmd.substring(1).toInt();
    velocidadActual = constrain(vel, 0, 255);
    Serial.print("Velocidad configurada: ");
    Serial.println(velocidadActual);
  }
}

// =============================================
// FUNCIONES DE MOVIMIENTO (SIN CAMBIOS)
// =============================================

void avanzar(int vel) {
  // Motor A (Izquierdo) adelante
  digitalWrite(AIN1, HIGH);
  digitalWrite(AIN2, LOW);
  analogWrite(PWMA, vel);
  
  // Motor B (Derecho) adelante
  digitalWrite(BIN1, HIGH);
  digitalWrite(BIN2, LOW);
  analogWrite(PWMB, vel);
}

void retroceder(int vel) {
  // Motor A (Izquierdo) atrás
  digitalWrite(AIN1, LOW);
  digitalWrite(AIN2, HIGH);
  analogWrite(PWMA, vel);
  
  // Motor B (Derecho) atrás
  digitalWrite(BIN1, LOW);
  digitalWrite(BIN2, HIGH);
  analogWrite(PWMB, vel);
}

void girarIzquierda(int vel) {
  // Motor A (Izquierdo) atrás
  digitalWrite(AIN1, LOW);
  digitalWrite(AIN2, HIGH);
  analogWrite(PWMA, vel);
  
  // Motor B (Derecho) adelante
  digitalWrite(BIN1, HIGH);
  digitalWrite(BIN2, LOW);
  analogWrite(PWMB, vel);
}

void girarDerecha(int vel) {
  // Motor A (Izquierdo) adelante
  digitalWrite(AIN1, HIGH);
  digitalWrite(AIN2, LOW);
  analogWrite(PWMA, vel);
  
  // Motor B (Derecho) atrás
  digitalWrite(BIN1, LOW);
  digitalWrite(BIN2, HIGH);
  analogWrite(PWMB, vel);
}

void detenerMotores() {
  // Detener ambos motores INMEDIATO
  digitalWrite(AIN1, LOW);
  digitalWrite(AIN2, LOW);
  analogWrite(PWMA, 0);
  
  digitalWrite(BIN1, LOW);
  digitalWrite(BIN2, LOW);
  analogWrite(PWMB, 0);
  
  velocidadMotorA = 0;
  velocidadMotorB = 0;
  velocidadObjetivoA = 0;
  velocidadObjetivoB = 0;
}

void detenerMotoresSuave() {
  // Detener con desaceleración gradual
  velocidadObjetivoA = 0;
  velocidadObjetivoB = 0;
}

// =============================================
// CONTROL JOYSTICK (SIN CAMBIOS)
// =============================================

void aplicarJoystick(int x, int y) {
  // Algoritmo de mezcla para control tipo tanque
  // X = giro (-100 izq, +100 der)
  // Y = avance (-100 atrás, +100 adelante)
  
  int motorIzq = y + x;  // Motor A (Izquierdo)
  int motorDer = y - x;  // Motor B (Derecho)
  
  // Limitar a rango -100 a 100
  motorIzq = constrain(motorIzq, -100, 100);
  motorDer = constrain(motorDer, -100, 100);
  
  // Convertir a PWM (0-255)
  int velBase = modoTurbo ? multiplicadorTurbo : velocidadActual;
  int pwmIzq = map(abs(motorIzq), 0, 100, 0, velBase);
  int pwmDer = map(abs(motorDer), 0, 100, 0, velBase);
  
  // Aplicar dirección Motor A (Izquierdo)
  if (motorIzq > 5) {  // Umbral deadzone
    digitalWrite(AIN1, HIGH);
    digitalWrite(AIN2, LOW);
    velocidadObjetivoA = pwmIzq;
  } else if (motorIzq < -5) {
    digitalWrite(AIN1, LOW);
    digitalWrite(AIN2, HIGH);
    velocidadObjetivoA = pwmIzq;
  } else {
    velocidadObjetivoA = 0;
  }
  
  // Aplicar dirección Motor B (Derecho)
  if (motorDer > 5) {  // Umbral deadzone
    digitalWrite(BIN1, HIGH);
    digitalWrite(BIN2, LOW);
    velocidadObjetivoB = pwmDer;
  } else if (motorDer < -5) {
    digitalWrite(BIN1, LOW);
    digitalWrite(BIN2, HIGH);
    velocidadObjetivoB = pwmDer;
  } else {
    velocidadObjetivoB = 0;
  }
}

// =============================================
// ACELERACION SUAVE (SIN CAMBIOS)
// =============================================

void aplicarAceleracionSuave() {
  // Motor A
  if (velocidadMotorA < velocidadObjetivoA) {
    velocidadMotorA += ACELERACION;
    if (velocidadMotorA > velocidadObjetivoA) velocidadMotorA = velocidadObjetivoA;
  } else if (velocidadMotorA > velocidadObjetivoA) {
    velocidadMotorA -= ACELERACION;
    if (velocidadMotorA < velocidadObjetivoA) velocidadMotorA = velocidadObjetivoA;
  }
  
  // Motor B
  if (velocidadMotorB < velocidadObjetivoB) {
    velocidadMotorB += ACELERACION;
    if (velocidadMotorB > velocidadObjetivoB) velocidadMotorB = velocidadObjetivoB;
  } else if (velocidadMotorB > velocidadObjetivoB) {
    velocidadMotorB -= ACELERACION;
    if (velocidadMotorB < velocidadObjetivoB) velocidadMotorB = velocidadObjetivoB;
  }
  
  // Aplicar PWM
  analogWrite(PWMA, velocidadMotorA);
  analogWrite(PWMB, velocidadMotorB);
  
  // Si ambos motores están en 0, asegurar pines en LOW
  if (velocidadMotorA == 0) {
    digitalWrite(AIN1, LOW);
    digitalWrite(AIN2, LOW);
  }
  if (velocidadMotorB == 0) {
    digitalWrite(BIN1, LOW);
    digitalWrite(BIN2, LOW);
  }
}

// =============================================
// NUEVAS FUNCIONES PARA TESTING
// =============================================

void testRapidoMotores() {
  Serial.println("Test Motor A (Izquierdo)...");
  avanzar(velocidadMedia);
  delay(500);
  
  Serial.println("Test Motor B (Derecho)...");
  retroceder(velocidadMedia);
  delay(500);
  
  Serial.println("Test Giro Izquierda...");
  girarIzquierda(velocidadMedia);
  delay(500);
  
  Serial.println("Test Giro Derecha...");
  girarDerecha(velocidadMedia);
  delay(500);
  
  Serial.println("Test Completo");
  detenerMotores();
}

void mostrarEstado() {
  Serial.println("=== ESTADO ROBOT ===");
  Serial.print("Turbo: ");
  Serial.println(modoTurbo ? "ON" : "OFF");
  Serial.print("Velocidad Actual: ");
  Serial.println(velocidadActual);
  Serial.print("Motor A (Izq): ");
  Serial.println(velocidadMotorA);
  Serial.print("Motor B (Der): ");
  Serial.println(velocidadMotorB);
  Serial.print("Joystick X: ");
  Serial.print(joystickX);
  Serial.print(" Y: ");
  Serial.println(joystickY);
  Serial.println("==================");
}

void mostrarAyuda() {
  Serial.println("=== COMANDOS DISPONIBLES ===");
  Serial.println("APP (Originales):");
  Serial.println("A/a - Avanzar rapido/lento");
  Serial.println("R/r - Retroceder rapido/lento");
  Serial.println("I/i - Izquierda rapido/lento");
  Serial.println("D/d - Derecha rapido/lento");
  Serial.println("P/p - Parar");
  Serial.println("T/t - Turbo ON/OFF");
  Serial.println("X/x - Test completo motores");
  Serial.println("");
  Serial.println("TESTING (Monitor Bluetooth):");
  Serial.println("Z/z - Avanzar test rapido/lento");
  Serial.println("S/s - Retroceder test rapido/lento");
  Serial.println("Q/q - Izquierda test rapido/lento");
  Serial.println("E/e - Derecha test rapido/lento");
  Serial.println("W/w - Parar test");
  Serial.println("F/f - Test rapido motores");
  Serial.println("G/g - Mostrar estado");
  Serial.println("H/h - Esta ayuda");
  Serial.println("");
  Serial.println("AVANZADOS:");
  Serial.println("Jxxx,yyy - Joystick (ej: J050,100)");
  Serial.println("Vxxx - Velocidad (ej: V200)");
  Serial.println("============================");
}

// =============================================
// TEST DE MOTORES ORIGINAL (SIN CAMBIOS)
// =============================================

void testMotores() {
  Serial.println("Iniciando test completo de motores...");
  
  // Test Motor A (Izquierdo)
  Serial.println("Test Motor A adelante...");
  digitalWrite(AIN1, HIGH);
  digitalWrite(AIN2, LOW);
  analogWrite(PWMA, velocidadMedia);
  delay(1000);
  
  Serial.println("Test Motor A atras...");
  digitalWrite(AIN1, LOW);
  digitalWrite(AIN2, HIGH);
  analogWrite(PWMA, velocidadMedia);
  delay(1000);
  
  digitalWrite(AIN1, LOW);
  digitalWrite(AIN2, LOW);
  analogWrite(PWMA, 0);
  delay(300);
  
  // Test Motor B (Derecho)
  Serial.println("Test Motor B adelante...");
  digitalWrite(BIN1, HIGH);
  digitalWrite(BIN2, LOW);
  analogWrite(PWMB, velocidadMedia);
  delay(1000);
  
  Serial.println("Test Motor B atras...");
  digitalWrite(BIN1, LOW);
  digitalWrite(BIN2, HIGH);
  analogWrite(PWMB, velocidadMedia);
  delay(1000);
  
  digitalWrite(BIN1, LOW);
  digitalWrite(BIN2, LOW);
  analogWrite(PWMB, 0);
  delay(300);
  
  // Test ambos motores
  Serial.println("Test ambos adelante...");
  avanzar(velocidadMedia);
  delay(1000);
  
  Serial.println("Test ambos atras...");
  retroceder(velocidadMedia);
  delay(1000);
  
  Serial.println("Test giro izquierda...");
  girarIzquierda(velocidadMedia);
  delay(800);
  
  Serial.println("Test giro derecha...");
  girarDerecha(velocidadMedia);
  delay(800);
  
  Serial.println("Test completo finalizado");
  detenerMotores();
}