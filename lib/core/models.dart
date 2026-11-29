// Data classes for nexinx-api responses. Only the fields the app uses are parsed.

typedef Json = Map<String, dynamic>;

DateTime? _date(Object? v) => v == null ? null : DateTime.tryParse('$v')?.toLocal();
String? _str(Object? v) => v?.toString();
int _int(Object? v) => v is int ? v : int.tryParse('$v') ?? 0;

class PageResult<T> {
  PageResult({required this.items, required this.total, required this.page, required this.pages});
  final List<T> items;
  final int total;
  final int page;
  final int pages;

  factory PageResult.fromJson(Json j, T Function(Json) parse) => PageResult(
        items: (j['items'] as List).map((e) => parse(e as Json)).toList(),
        total: _int(j['total']),
        page: _int(j['page']),
        pages: _int(j['pages']),
      );
}

class Ref {
  Ref(this.id, this.name);
  final String id;
  final String name;
  static Ref? fromJson(Object? j) => j is Json ? Ref('${j['id']}', '${j['name']}') : null;
}

// ---------------------------------------------------------------- users

enum Role { superadmin, admin, manager, viewer }

Role _role(Object? v) => Role.values.firstWhere((r) => r.name == v, orElse: () => Role.viewer);

const roleLabels = {
  Role.superadmin: 'Super admin',
  Role.admin: 'Admin',
  Role.manager: 'Manager',
  Role.viewer: 'Viewer',
};

class User {
  User.fromJson(Json j)
      : id = '${j['id']}',
        email = '${j['email']}',
        fullName = '${j['full_name']}',
        role = _role(j['role']),
        isActive = j['is_active'] == true,
        isApproved = j['is_approved'] != false,
        lockedAt = _date(j['locked_at']),
        lastLoginAt = _date(j['last_login_at']),
        createdAt = _date(j['created_at']);

  final String id;
  final String email;
  final String fullName;
  final Role role;
  final bool isActive;
  final bool isApproved;
  final DateTime? lockedAt;
  final DateTime? lastLoginAt;
  final DateTime? createdAt;

  bool get isSuperAdmin => role == Role.superadmin;
  bool get isAdmin => role == Role.admin || isSuperAdmin;
  bool get canManage => isAdmin || role == Role.manager;
  String get firstName => fullName.split(' ').first;
}

// ---------------------------------------------------------------- areas & racks

class Area {
  Area.fromJson(Json j)
      : id = '${j['id']}',
        name = '${j['name']}',
        code = '${j['code']}',
        location = _str(j['location']),
        description = _str(j['description']),
        rackCount = _int(j['rack_count']),
        createdAt = _date(j['created_at']);

  final String id;
  final String name;
  final String code;
  final String? location;
  final String? description;
  final int rackCount;
  final DateTime? createdAt;
}

const rackStatuses = ['active', 'maintenance', 'offline'];

class Rack {
  Rack.fromJson(Json j)
      : id = '${j['id']}',
        name = '${j['name']}',
        code = '${j['code']}',
        areaId = '${j['area_id']}',
        area = Ref.fromJson(j['area']),
        defaultTemplate = Ref.fromJson(j['default_template']),
        levels = _int(j['levels']),
        slotsPerLevel = _int(j['slots_per_level']),
        capacity = _int(j['capacity']),
        status = '${j['status']}',
        description = _str(j['description']);

  final String id;
  final String name;
  final String code;
  final String areaId;
  final Ref? area;
  final Ref? defaultTemplate;
  final int levels;
  final int slotsPerLevel;
  final int capacity;
  final String status;
  final String? description;
}

// ---------------------------------------------------------------- products

class Product {
  Product.fromJson(Json j)
      : id = '${j['id']}',
        sku = '${j['sku']}',
        name = '${j['name']}',
        barcode = _str(j['barcode']),
        description = _str(j['description']),
        price = '${j['price']}',
        oldPrice = _str(j['old_price']),
        currency = '${j['currency'] ?? 'EUR'}',
        unit = _str(j['unit']),
        unitPrice = _str(j['unit_price']),
        category = _str(j['category']),
        origin = _str(j['origin']),
        promo = _str(j['promo']),
        url = _str(j['url']),
        images = ((j['images'] as List?) ?? const []).map((e) => '$e').toList(),
        labelCount = _int(j['label_count']),
        pendingChanges = _int(j['pending_changes']),
        updatedAt = _date(j['updated_at']);

  final String id;
  final String sku;
  final String name;
  final String? barcode;
  final String? description;
  final String price;
  final String? oldPrice;
  final String currency;
  final String? unit;
  final String? unitPrice;
  final String? category;
  final String? origin;
  final String? promo;
  final String? url;
  final List<String> images;
  final int labelCount;
  final int pendingChanges;
  final DateTime? updatedAt;
}

// ---------------------------------------------------------------- labels

const labelSizes = ['1.54', '2.13', '2.66', '2.9', '3.5', '4.2', '4.3', '5.8', '7.5', '10.1', '12.5'];
const colorModes = {'bw': 'Black / white', 'bwr': 'Black / white / red', 'bwy': 'Black / white / yellow'};

class LabelProduct {
  LabelProduct.fromJson(Json j)
      : id = '${j['id']}',
        sku = '${j['sku']}',
        name = '${j['name']}',
        price = '${j['price']}',
        currency = '${j['currency'] ?? 'EUR'}';
  final String id;
  final String sku;
  final String name;
  final String price;
  final String currency;
}

class Label {
  Label.fromJson(Json j)
      : id = '${j['id']}',
        tagId = '${j['tag_id']}',
        size = '${j['size']}',
        colorMode = '${j['color_mode']}',
        status = '${j['status']}',
        product = j['product'] is Json ? LabelProduct.fromJson(j['product'] as Json) : null,
        template = Ref.fromJson(j['template']),
        station = j['station'] is Json ? Ref('${j['station']['id']}', '${j['station']['name']}') : null,
        rackName = j['rack'] is Json ? '${j['rack']['name']}' : null,
        level = j['level'] as int?,
        slot = j['slot'] as int?,
        batteryVoltage = (j['battery_voltage'] as num?)?.toDouble(),
        temperature = j['temperature'] as int?,
        rfPower = j['rf_power'] as int?,
        statusReportedAt = _date(j['status_reported_at']),
        notes = _str(j['notes']),
        lastError = _str(j['last_error']),
        lastSyncedAt = _date(j['last_synced_at']),
        lastPushedAt = _date(j['last_pushed_at']),
        updatedAt = _date(j['updated_at']);

  final String id;
  final String tagId;
  final String size;
  final String colorMode;
  final String status; // unbound | pending | synced | failed
  final LabelProduct? product;
  final Ref? template;
  final Ref? station;
  final String? rackName;
  final int? level;
  final int? slot;
  // Reported with the answer to the last update (never polled).
  final double? batteryVoltage;
  final int? temperature;
  final int? rfPower;
  final DateTime? statusReportedAt;

  /// Same threshold as the API's ESL_LOW_BATTERY_VOLTS.
  bool get lowBattery => batteryVoltage != null && batteryVoltage! < 2.5;
  final String? notes;
  final String? lastError;
  final DateTime? lastSyncedAt;
  final DateTime? lastPushedAt;
  final DateTime? updatedAt;

  String get location {
    if (rackName == null) return '—';
    if (level == null) return rackName!;
    return '$rackName · level $level${slot != null ? ', slot $slot' : ''}';
  }
}

class BindResult {
  BindResult.fromJson(Json j)
      : label = Label.fromJson(j['label'] as Json),
        message = '${j['message']}';
  final Label label;
  final String message;
}

class SlotCell {
  SlotCell.fromJson(Json j)
      : level = _int(j['level']),
        slot = _int(j['slot']),
        label = j['label'] is Json ? Label.fromJson(j['label'] as Json) : null;
  final int level;
  final int slot;
  final Label? label;
}

class PushJob {
  PushJob.fromJson(Json j)
      : id = '${j['id']}',
        tagId = '${j['tag_id']}',
        stationCode = _str(j['station_code']),
        reason = '${j['reason']}',
        status = '${j['status']}',
        attempts = _int(j['attempts']),
        error = _str(j['error']),
        createdAt = _date(j['created_at']);
  final String id;
  final String tagId;
  final String? stationCode;
  final String reason;
  final String status;
  final int attempts;
  final String? error;
  final DateTime? createdAt;
}

// ---------------------------------------------------------------- templates

class Template {
  Template.fromJson(Json j)
      : id = '${j['id']}',
        name = '${j['name']}',
        description = _str(j['description']),
        size = '${j['size']}',
        width = _int(j['width']),
        height = _int(j['height']),
        colorMode = '${j['color_mode']}',
        orientation = '${j['orientation']}',
        isActive = j['is_active'] == true,
        isDefault = j['is_default'] == true,
        rackCount = _int(j['rack_count']),
        elementCount = ((j['elements'] as List?) ?? const []).length,
        updatedAt = _date(j['updated_at']);

  final String id;
  final String name;
  final String? description;
  final String size;
  final int width;
  final int height;
  final String colorMode;
  final String orientation;
  final bool isActive;
  final bool isDefault; // used for labels of this size without their own template or a rack default
  final int rackCount;
  final int elementCount;
  final DateTime? updatedAt;
}

// ---------------------------------------------------------------- stations

class Station {
  Station.fromJson(Json j)
      : id = '${j['id']}',
        code = '${j['code']}',
        name = '${j['name']}',
        area = Ref.fromJson(j['area']),
        isEnabled = j['is_enabled'] == true,
        online = j['online'] == true,
        labelCount = _int(j['label_count']),
        notes = _str(j['notes']),
        lastSeenAt = _date(j['last_seen_at']),
        lastHeartbeat = j['last_heartbeat'] as Json?,
        lastMessage = _str(j['last_message']);

  final String id;
  final String code;
  final String name;
  final Ref? area;
  final bool isEnabled;
  final bool online;
  final int labelCount;
  final String? notes;
  final DateTime? lastSeenAt;
  final Json? lastHeartbeat;
  final String? lastMessage;
}

// ---------------------------------------------------------------- dashboard

class Activity {
  Activity.fromJson(Json j)
      : summary = '${j['summary']}',
        userName = j['user'] is Json ? '${j['user']['full_name']}' : null,
        createdAt = _date(j['created_at']);
  final String summary;
  final String? userName;
  final DateTime? createdAt;
}

class DashboardStats {
  DashboardStats.fromJson(Json j)
      : totalProducts = _int(j['total_products']),
        totalLabels = _int(j['total_labels']),
        boundLabels = _int(j['bound_labels']),
        totalStations = _int(j['total_stations']),
        onlineStations = _int(j['online_stations']),
        pendingUpdates = _int(j['pending_updates']),
        failedUpdates24h = _int(j['failed_updates_24h']),
        totalAreas = _int(j['total_areas']),
        totalRacks = _int(j['total_racks']),
        totalTemplates = _int(j['total_templates']),
        labelsByStatus = {
          for (final c in (j['labels_by_status'] as List? ?? const [])) '${c['label']}': _int(c['value']),
        },
        recentActivity = (j['recent_activity'] as List? ?? const []).map((e) => Activity.fromJson(e as Json)).toList();

  final int totalProducts;
  final int totalLabels;
  final int boundLabels;
  final int totalStations;
  final int onlineStations;
  final int pendingUpdates;
  final int failedUpdates24h;
  final int totalAreas;
  final int totalRacks;
  final int totalTemplates;
  final Map<String, int> labelsByStatus;
  final List<Activity> recentActivity;
}

class MqttStatus {
  MqttStatus.fromJson(Json j)
      : workerRunning = j['worker_running'] == true,
        connected = j['connected'] == true,
        lastError = _str(j['last_error']);
  final bool workerRunning;
  final bool connected;
  final String? lastError;
  bool get ok => workerRunning && connected;
}
