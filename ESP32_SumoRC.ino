/*
 * =============================================
 * ROBOT SOCCER RC - ESP32 BLE VERSION
 * =============================================
 * Placa: ESP32 Dev Module
 * Driver: TB6612FNG
 * Bluetooth: Built-in BLE (Server)
 * 
 * PINES TB6612FNG (ESP32):
 * Motor A: PWMA=4, AIN1=17, AIN2=16
 * Motor B: PWMB=22, BIN1=13, BIN2=23
 * =============================================
 */

#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>
#include <BLE2902.h>

// ---- PINES MOTOR (TB6612FNG) ----
#define PWMA 4     // PWM Motor A
#define AIN1 17
#define AIN2 16

#define PWMB 22    // PWM Motor B
#define BIN1 13
#define BIN2 23

// ---- PARAMETROS PWM ----
const uint32_t PWM_FREQ = 20000; // 20 kHz
const uint8_t PWM_RES  = 8;      // 8 bits (0-255)

// ---- BLE UUIDs (Nordic UART Service - Estándar y Estable para iOS) ----
#define SERVICE_UUID           "6E400001-B5A3-F393-E0A9-E50E24DCCA9E"
#define CHARACTERISTIC_RX_UUID "6E400002-B5A3-F393-E0A9-E50E24DCCA9E" // App escribe aquí (TX en App)
#define CHARACTERISTIC_TX_UUID "6E400003-B5A3-F393-E0A9-E50E24DCCA9E" // App lee de aquí (RX en App)

// ---- DECLARACIONES ANTICIPADAS DE FUNCIONES ----
void avanzar(int vel);
void retroceder(int vel);
void girarIzquierda(int vel);
void girarDerecha(int vel);
void detenerMotores();
void testMotores();
void aplicarJoystick(int x, int y);
void controlarMotorA(int valor, int velMax);
void controlarMotorB(int valor, int velMax);

BLEServer* pServer = NULL;
BLECharacteristic* pTxCharacteristic = NULL;
BLECharacteristic* pRxCharacteristic = NULL;
bool deviceConnected = false;
bool oldDeviceConnected = false;

// ---- VARIABLES DE CONTROL ----
int velocidadActual = 180;
bool modoTurbo = false;
int multiplicadorTurbo = 255;

// ---- CLASE CALLBACKS BLE ----
class MyServerCallbacks: public BLEServerCallbacks {
    void onConnect(BLEServer* pServer) {
      deviceConnected = true;
      Serial.println("Dispositivo conectado");
    };

    void onDisconnect(BLEServer* pServer) {
      deviceConnected = false;
      Serial.println("Dispositivo desconectado");
      // Reiniciar publicidad para permitir reconexión
      pServer->getAdvertising()->start();
    }
};

class MyCallbacks: public BLECharacteristicCallbacks {
    void onWrite(BLECharacteristic *pCharacteristic) {
      String rxValue = pCharacteristic->getValue();

      if (rxValue.length() > 0) {
        // Procesar comando
        char cmd = rxValue[0];
        
        // Si es comando complejo (Jxxx,yyy o Vxxx)
        if (cmd == 'J' || cmd == 'V') {
          procesarComandoComplejo(String(rxValue.c_str()));
        } else {
          procesarComando(cmd);
        }
      }
    }
    
    void procesarComando(char cmd) {
      int vel = modoTurbo ? multiplicadorTurbo : velocidadActual;
      
      switch (cmd) {
        case 'A': avanzar(255); break;       // Avanzar Rápido
        case 'a': avanzar(150); break;       // Avanzar Lento
        
        case 'R': retroceder(255); break;    // Retroceder Rápido
        case 'r': retroceder(150); break;    // Retroceder Lento
        
        case 'I': girarIzquierda(255); break;// Izquierda Rápido
        case 'i': girarIzquierda(150); break;// Izquierda Lento
        
        case 'D': girarDerecha(255); break;  // Derecha Rápido
        case 'd': girarDerecha(150); break;  // Derecha Lento
        
        case 'P': 
        case 'p': detenerMotores(); break;
        
        case 'T': 
        case 't': 
          modoTurbo = !modoTurbo; 
          Serial.print("Turbo: "); Serial.println(modoTurbo);
          break;
          
        case 'X':
        case 'x': testMotores(); break;
      }
    }

    void procesarComandoComplejo(String cmd) {
      // Joystick: Jxxx,yyy
      if (cmd.startsWith("J")) {
        int comaPos = cmd.indexOf(',');
        if (comaPos > 0) {
          int x = cmd.substring(1, comaPos).toInt();
          int y = cmd.substring(comaPos + 1).toInt();
          aplicarJoystick(x, y);
        }
      }
      // Velocidad: Vxxx
      else if (cmd.startsWith("V")) {
        int vel = cmd.substring(1).toInt();
        velocidadActual = constrain(vel, 0, 255);
      }
    }
};

// ---- SETUP ----
void setup() {
  Serial.begin(115200);
  
  // Configurar pines
  pinMode(AIN1, OUTPUT);
  pinMode(AIN2, OUTPUT);
  pinMode(BIN1, OUTPUT);
  pinMode(BIN2, OUTPUT);
  
  // Configurar PWM (API 3.x)
  if (!ledcAttach(PWMA, PWM_FREQ, PWM_RES)) Serial.println("Error PWM A");
  if (!ledcAttach(PWMB, PWM_FREQ, PWM_RES)) Serial.println("Error PWM B");
  
  detenerMotores();

  // Inicializar BLE
  BLEDevice::init("ESP32_SumoRC");
  pServer = BLEDevice::createServer();
  pServer->setCallbacks(new MyServerCallbacks());

  BLEService *pService = pServer->createService(SERVICE_UUID);

  // Característica RX (Para recibir comandos de la App)
  pRxCharacteristic = pService->createCharacteristic(
                      CHARACTERISTIC_RX_UUID,
                      BLECharacteristic::PROPERTY_WRITE |
                      BLECharacteristic::PROPERTY_WRITE_NR
                    );

  pRxCharacteristic->setCallbacks(new MyCallbacks());

  // Característica TX (Para enviar notificaciones a la App)
  pTxCharacteristic = pService->createCharacteristic(
                      CHARACTERISTIC_TX_UUID,
                      BLECharacteristic::PROPERTY_NOTIFY
                    );
  
  pTxCharacteristic->addDescriptor(new BLE2902());

  pService->start();

  BLEAdvertising *pAdvertising = BLEDevice::getAdvertising();
  pAdvertising->addServiceUUID(SERVICE_UUID);
  pAdvertising->setScanResponse(true);
  pAdvertising->setMinPreferred(0x06); 
  pAdvertising->setMinPreferred(0x12);
  BLEDevice::startAdvertising();
  
  Serial.println("ESP32 BLE Listo. Esperando conexión...");
}

// ---- LOOP ----
void loop() {
  // Gestión de conexión/desconexión
  if (!deviceConnected && oldDeviceConnected) {
      delay(500); // Dar tiempo al stack bluetooth
      pServer->startAdvertising(); // Reiniciar publicidad
      Serial.println("Reiniciando publicidad...");
      oldDeviceConnected = deviceConnected;
  }
  
  if (deviceConnected && !oldDeviceConnected) {
      oldDeviceConnected = deviceConnected;
  }
  
  delay(10);
}

// ---- FUNCIONES MOTOR ----

void avanzar(int vel) {
  digitalWrite(AIN1, HIGH);
  digitalWrite(AIN2, LOW);
  ledcWrite(PWMA, vel);
  
  digitalWrite(BIN1, HIGH);
  digitalWrite(BIN2, LOW);
  ledcWrite(PWMB, vel);
}

void retroceder(int vel) {
  digitalWrite(AIN1, LOW);
  digitalWrite(AIN2, HIGH);
  ledcWrite(PWMA, vel);
  
  digitalWrite(BIN1, LOW);
  digitalWrite(BIN2, HIGH);
  ledcWrite(PWMB, vel);
}

void girarIzquierda(int vel) {
  digitalWrite(AIN1, LOW);
  digitalWrite(AIN2, HIGH);
  ledcWrite(PWMA, vel);
  
  digitalWrite(BIN1, HIGH);
  digitalWrite(BIN2, LOW);
  ledcWrite(PWMB, vel);
}

void girarDerecha(int vel) {
  digitalWrite(AIN1, HIGH);
  digitalWrite(AIN2, LOW);
  ledcWrite(PWMA, vel);
  
  digitalWrite(BIN1, LOW);
  digitalWrite(BIN2, HIGH);
  ledcWrite(PWMB, vel);
}

void detenerMotores() {
  digitalWrite(AIN1, LOW);
  digitalWrite(AIN2, LOW);
  ledcWrite(PWMA, 0);
  
  digitalWrite(BIN1, LOW);
  digitalWrite(BIN2, LOW);
  ledcWrite(PWMB, 0);
}

void aplicarJoystick(int x, int y) {
  // Mezcla tipo tanque
  int motorIzq = y + x;
  int motorDer = y - x;
  
  motorIzq = constrain(motorIzq, -100, 100);
  motorDer = constrain(motorDer, -100, 100);
  
  int velBase = modoTurbo ? multiplicadorTurbo : velocidadActual;
  
  controlarMotorA(motorIzq, velBase);
  controlarMotorB(motorDer, velBase);
}

void controlarMotorA(int valor, int velMax) {
  int pwm = map(abs(valor), 0, 100, 0, velMax);
  if (valor > 5) {
    digitalWrite(AIN1, HIGH);
    digitalWrite(AIN2, LOW);
    ledcWrite(PWMA, pwm);
  } else if (valor < -5) {
    digitalWrite(AIN1, LOW);
    digitalWrite(AIN2, HIGH);
    ledcWrite(PWMA, pwm);
  } else {
    ledcWrite(PWMA, 0);
  }
}

void controlarMotorB(int valor, int velMax) {
  int pwm = map(abs(valor), 0, 100, 0, velMax);
  if (valor > 5) {
    digitalWrite(BIN1, HIGH);
    digitalWrite(BIN2, LOW);
    ledcWrite(PWMB, pwm);
  } else if (valor < -5) {
    digitalWrite(BIN1, LOW);
    digitalWrite(BIN2, HIGH);
    ledcWrite(PWMB, pwm);
  } else {
    ledcWrite(PWMB, 0);
  }
}

void testMotores() {
  avanzar(200); delay(500);
  retroceder(200); delay(500);
  detenerMotores();
}
