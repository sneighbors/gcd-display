// BLE frame format: [MSG_TYPE uint8 | PAYLOAD_LEN uint16 BE | JSON payload]
// Matches GCD firmware src/tasks/ble_task.h

// ── Message types (ESP32 → Android) ──────────────────────────────────────────
const int msgHello     = 0x01;
const int msgGps       = 0x02;
const int msgTelemetry = 0x03;
const int msgWeather   = 0x04;
const int msgVenue     = 0x05;
const int msgStatus    = 0x06;
const int msgSettings  = 0x07;
const int msgChat      = 0x08;
const int msgChatClear = 0x09;
const int msgAlert     = 0x0A;
const int msgAck       = 0x0B;

// ── Command types (Android → ESP32) ──────────────────────────────────────────
const int cmdPing       = 0x80;
const int cmdReqState   = 0x81;
const int cmdReqChat    = 0x82;
const int cmdSendChat   = 0x83;
const int cmdSetHome    = 0x84;
const int cmdPairGci    = 0x85;
const int cmdUnpairGci  = 0x86;
const int cmdRebootMesh = 0x87;
const int cmdRebootGcd  = 0x88;
const int cmdResetPrefs = 0x89;
const int cmdTripReset  = 0x8A;
const int cmdSvcReset   = 0x8B;
const int cmdMarkRead   = 0x8C;
const int cmdSet        = 0x8D;

// ── Alert codes (MSG_ALERT payload "code" field) ──────────────────────────────
const int alertNewBroadcast = 1;
const int alertNewDm        = 2;
const int alertFuelLow      = 3;
const int alertGciLost      = 5;
const int alertGciConnected = 6;

// ── Device name ───────────────────────────────────────────────────────────────
// Mirrors BLE_DEVICE_NAME_PREFIX in src/config.h.
// Runtime name is "GCD-XXYYZZ" (last 3 MAC bytes); scan filters on this prefix.
const String bleDeviceNamePrefix = 'GCD-';

// ── GATT UUIDs ────────────────────────────────────────────────────────────────
const String gcdServiceUuid = 'a0f3f001-2b45-4c9a-8b6d-e1234f567890';
const String gcdTxUuid      = 'a0f3f002-2b45-4c9a-8b6d-e1234f567890'; // notify
const String gcdRxUuid      = 'a0f3f003-2b45-4c9a-8b6d-e1234f567890'; // write

const int blePayloadMax = 256;

/// Build a wire frame: [msg_type | payload_len_hi | payload_len_lo | payload]
List<int> buildFrame(int msgType, String json) {
  final payload = json.codeUnits;
  final len = payload.length;
  return [msgType, (len >> 8) & 0xFF, len & 0xFF, ...payload];
}

/// Parse a raw notification into (msgType, jsonString).
/// Returns null if the frame is malformed.
(int, String)? parseFrame(List<int> data) {
  if (data.length < 3) return null;
  final msgType   = data[0];
  final payLen    = (data[1] << 8) | data[2];
  if (data.length < 3 + payLen) return null;
  final json = String.fromCharCodes(data.sublist(3, 3 + payLen));
  return (msgType, json);
}
