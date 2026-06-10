import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../ble/ble_protocol.dart';

class ChatMessage {
  final int from;
  final int to;
  final int channel;
  final int timestamp;
  final bool outgoing;
  final String text;
  bool read;

  ChatMessage({
    required this.from,
    required this.to,
    required this.channel,
    required this.timestamp,
    required this.outgoing,
    required this.text,
    this.read = false,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        from:      j['from']      ?? 0,
        to:        j['to']        ?? 0,
        channel:   j['ch']        ?? 0,
        timestamp: j['ts']        ?? 0,
        outgoing:  j['out']       ?? false,
        text:      j['text']      ?? '',
        read:      j['read']      ?? false,
      );
}

class ForecastPeriod {
  final String hour;
  final String glyph;
  final String temp;
  final String precip;
  const ForecastPeriod({
    required this.hour,
    required this.glyph,
    required this.temp,
    required this.precip,
  });
}

/// Single ChangeNotifier holding all state received from the GCD ESP32.
class GcdState extends ChangeNotifier {
  // ── Connection ──────────────────────────────────────────────────────────────
  bool connected = false;

  // ── GPS (MSG_GPS 0x02) ───────────────────────────────────────────────────────
  String lat       = '--';
  String lon       = '--';
  String altitude  = '--';
  int    speed     = 0;    // mph integer
  String heading   = '--';
  String satsHdop  = '--';
  String curDate   = '--';
  String curTime   = '--';
  bool   atHome    = false;

  // ── Telemetry (MSG_TELEMETRY 0x03) ──────────────────────────────────────────
  double battVolts    = 0;
  double fuelPct      = 0;   // -1 = no sensor
  double airTemp      = 0;
  int    headlights   = 0;   // 0=off, 1=on, -1=unknown
  int    luxNow       = -1;
  bool   espnowConn   = false;

  // ── Weather (MSG_WEATHER 0x04) ───────────────────────────────────────────────
  String wxRcvTime   = '';
  String wxCurTemp   = '';
  List<ForecastPeriod> forecast = [];

  // ── Venue (MSG_VENUE 0x05) ───────────────────────────────────────────────────
  String venueData     = '';
  String venueRcvTime  = '';

  // ── Status (MSG_STATUS 0x06) ─────────────────────────────────────────────────
  String espnowStatus    = '';
  String gcdVersion      = '';
  String gciVersion      = '';
  String meshConnected   = '';
  String cydMac          = '';
  double accumDist       = 0;
  double tripDist        = 0;
  double hrsSinceSvc     = 0;

  // ── Settings (MSG_SETTINGS 0x07) ─────────────────────────────────────────────
  int    dayBacklight    = 10;
  int    nightBacklight  = 5;
  int    speakerVol      = 50;
  double fuelLowPct      = 20;
  int    backlightTimeout= 5;
  int    fuelSensorType  = 0;
  int    svcIntervalHrs  = 100;
  double tempAdj         = 0;
  bool   flipScreen      = false;
  String espnowGciMac    = 'NONE';
  bool   meshEnabled     = true;
  bool   espnowEnabled   = true;

  // ── Chat (MSG_CHAT 0x08) ─────────────────────────────────────────────────────
  final List<ChatMessage> chat = [];
  int unreadDms = 0;

  // ── Pending alert ─────────────────────────────────────────────────────────────
  int? lastAlertCode;
  String lastAlertText = '';

  // ─────────────────────────────────────────────────────────────────────────────

  void setConnected(bool v) {
    connected = v;
    if (!v) {
      // Reset volatile state on disconnect
      espnowStatus = 'Disconnected';
    }
    notifyListeners();
  }

  void applyMessage(int msgType, String jsonStr) {
    try {
      final j = jsonDecode(jsonStr) as Map<String, dynamic>;
      switch (msgType) {
        case msgGps:       _applyGps(j);
        case msgTelemetry: _applyTelemetry(j);
        case msgWeather:   _applyWeather(j);
        case msgVenue:     _applyVenue(j);
        case msgStatus:    _applyStatus(j);
        case msgSettings:  _applySettings(j);
        case msgChat:      _applyChat(j);
        case msgChatClear: chat.clear(); unreadDms = 0;
        case msgAlert:     _applyAlert(j);
        default: return; // hello, ack — no state to update
      }
    } catch (_) {
      // malformed JSON — ignore
    }
    notifyListeners();
  }

  void _applyGps(Map<String, dynamic> j) {
    lat      = j['lat']     ?? lat;
    lon      = j['lon']     ?? lon;
    altitude = j['alt']     ?? altitude;
    speed    = (j['spd'] as num?)?.toInt() ?? speed;
    heading  = j['hdg']     ?? heading;
    satsHdop = j['sats']    ?? satsHdop;
    curDate  = j['date']    ?? curDate;
    curTime  = j['time']    ?? curTime;
    atHome   = j['at_home'] ?? atHome;
  }

  void _applyTelemetry(Map<String, dynamic> j) {
    battVolts  = (j['batt']        as num?)?.toDouble() ?? battVolts;
    fuelPct    = (j['fuel']        as num?)?.toDouble() ?? fuelPct;
    airTemp    = (j['temp']        as num?)?.toDouble() ?? airTemp;
    headlights = (j['lights']      as num?)?.toInt()    ?? headlights;
    luxNow     = (j['lux']         as num?)?.toInt()    ?? luxNow;
    espnowConn = j['espnow_conn']  ?? espnowConn;
  }

  void _applyWeather(Map<String, dynamic> j) {
    wxRcvTime  = j['rcv_time'] ?? wxRcvTime;
    wxCurTemp  = j['cur_temp'] ?? wxCurTemp;
    forecast = [];
    for (int i = 1; i <= 4; i++) {
      final hr     = j['fcast${i}_hr']     as String? ?? '';
      final glyph  = j['fcast${i}_glyph'] as String? ?? '';
      final temp   = j['fcast${i}_temp']  as String? ?? '';
      final precip = j['fcast${i}_precip']as String? ?? '';
      if (hr.isNotEmpty) {
        forecast.add(ForecastPeriod(hour: hr, glyph: glyph, temp: temp, precip: precip));
      }
    }
  }

  void _applyVenue(Map<String, dynamic> j) {
    venueData    = j['data']     ?? venueData;
    venueRcvTime = j['rcv_time'] ?? venueRcvTime;
  }

  void _applyStatus(Map<String, dynamic> j) {
    espnowStatus  = j['espnow_status']   ?? espnowStatus;
    gcdVersion    = j['gcd_version']     ?? gcdVersion;
    gciVersion    = j['gci_version']     ?? gciVersion;
    meshConnected = j['mesh_connected']  ?? meshConnected;
    cydMac        = j['cyd_mac']         ?? cydMac;
    accumDist     = (j['accum_dist']     as num?)?.toDouble() ?? accumDist;
    tripDist      = (j['trip_dist']      as num?)?.toDouble() ?? tripDist;
    hrsSinceSvc   = (j['hrs_since_svc'] as num?)?.toDouble() ?? hrsSinceSvc;
    espnowConn    = j['espnow_conn']     ?? espnowConn;
  }

  void _applySettings(Map<String, dynamic> j) {
    dayBacklight     = (j['day_bklt']      as num?)?.toInt()    ?? dayBacklight;
    nightBacklight   = (j['night_bklt']    as num?)?.toInt()    ?? nightBacklight;
    speakerVol       = (j['spkr_vol']      as num?)?.toInt()    ?? speakerVol;
    fuelLowPct       = (j['fuel_low_pct']  as num?)?.toDouble() ?? fuelLowPct;
    backlightTimeout = (j['bklt_timeout']  as num?)?.toInt()    ?? backlightTimeout;
    fuelSensorType   = (j['fuel_sensor']   as num?)?.toInt()    ?? fuelSensorType;
    svcIntervalHrs   = (j['svc_interval']  as num?)?.toInt()    ?? svcIntervalHrs;
    tempAdj          = (j['temp_adj']      as num?)?.toDouble() ?? tempAdj;
    flipScreen       = j['flip_screen']    ?? flipScreen;
    espnowGciMac     = j['gci_mac']        ?? espnowGciMac;
    meshEnabled      = j['mesh_enabled']   ?? meshEnabled;
    espnowEnabled    = j['espnow_enabled'] ?? espnowEnabled;
  }

  void _applyChat(Map<String, dynamic> j) {
    final msg = ChatMessage.fromJson(j);
    // Avoid duplicates when history is replayed on reconnect
    final isDuplicate = chat.any((m) =>
        m.from == msg.from && m.timestamp == msg.timestamp && m.text == msg.text);
    if (!isDuplicate) {
      chat.add(msg);
      if (!msg.outgoing && !msg.read &&
          msg.to != 0xFFFFFFFF) {
        unreadDms++;
      }
    }
  }

  void _applyAlert(Map<String, dynamic> j) {
    lastAlertCode = (j['code'] as num?)?.toInt();
    lastAlertText = j['msg'] ?? '';
  }

  void markChatRead() {
    for (final m in chat) {
      m.read = true;
    }
    unreadDms = 0;
    notifyListeners();
  }

  void clearTrip() {
    tripDist = 0;
    notifyListeners();
  }
}
