class TaskModel {
  final int? id;
  final int? remoteId;
  final String title;
  final String date;
  final String time;
  final String priority;
  final String status;
  final String category;
  final String? locationName;
  final double? latitude;
  final double? longitude;

  TaskModel({
    this.id,
    this.remoteId,
    required this.title,
    required this.date,
    this.time = '09:00',
    this.priority = 'media',
    this.status = 'todo',
    this.category = 'estudos',
    this.locationName,
    this.latitude,
    this.longitude,
  });

  /// Converte JSON vindo do FastAPI para TaskModel
  factory TaskModel.fromJson(Map<String, dynamic> json) {
    return TaskModel(
      remoteId: json['id'] as int?,
      title: json['title'] as String? ?? '',
      date: json['date'] as String? ?? '',
      time: json['time'] as String? ?? '09:00',
      priority: json['priority'] as String? ?? 'media',
      status: json['status'] as String? ?? 'todo',
      category: json['category'] as String? ?? 'estudos',
      locationName: json['location_name'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }

  /// Converte TaskModel para envio JSON ao FastAPI
  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'date': date,
      'time': time,
      'priority': priority,
      'status': status,
      'category': category,
      'location_name': locationName,
      'latitude': latitude,
      'longitude': longitude,
      'subtasks': [],
      'reminders': [],
    };
  }

  /// Converte registro do banco SQLite local para TaskModel
  factory TaskModel.fromMap(Map<String, dynamic> map) {
    return TaskModel(
      id: map['id'] as int?,
      remoteId: map['remote_id'] as int?,
      title: map['title'] as String,
      date: map['date'] as String,
      time: map['time'] as String,
      priority: map['priority'] as String,
      status: map['status'] as String,
      category: map['category'] as String,
      locationName: map['location_name'] as String?,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
    );
  }

  /// Converte TaskModel para inserção no SQLite local
  Map<String, dynamic> toMap(String userEmail) {
    return {
      if (id != null) 'id': id,
      'remote_id': remoteId,
      'user_email': userEmail,
      'title': title,
      'date': date,
      'time': time,
      'priority': priority,
      'status': status,
      'category': category,
      'location_name': locationName,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  TaskModel copyWith({
    int? id,
    int? remoteId,
    String? title,
    String? date,
    String? time,
    String? priority,
    String? status,
    String? category,
    String? locationName,
    double? latitude,
    double? longitude,
  }) {
    return TaskModel(
      id: id ?? this.id,
      remoteId: remoteId ?? this.remoteId,
      title: title ?? this.title,
      date: date ?? this.date,
      time: time ?? this.time,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      category: category ?? this.category,
      locationName: locationName ?? this.locationName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }
}