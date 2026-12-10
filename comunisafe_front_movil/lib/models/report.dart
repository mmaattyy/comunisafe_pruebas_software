import 'package:latlong2/latlong.dart';

class Coordinates {
  final double lat;
  final double lng;

  const Coordinates({required this.lat, required this.lng});

  LatLng toLatLng() => LatLng(lat, lng);
}

class Report {
  final String id;
  final String title;
  final String description;
  final String category; // 'Basura' | 'Luminarias' | 'Calles' | 'Animales' | 'Seguridad' | 'Otros'
  final String severity; // 'normal' | 'urgente' | 'critico'
  final String location;
  final String image;
  final List<String> images;
  final int likes;
  final int comments;
  final int views;
  final String authorId;
  final String authorName;
  final String createdAt;
  final Coordinates? coordinates;
  final bool isLiked;
  final String status; // 'abierto' | 'derivado_muni' | 'resuelto' | 'rechazado'
  final String? municipalityTicket;

  Report({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.severity,
    required this.location,
    required this.image,
    required this.images,
    required this.likes,
    required this.comments,
    required this.views,
    required this.authorId,
    required this.authorName,
    required this.createdAt,
    this.coordinates,
    required this.isLiked,
    this.status = 'abierto',
    this.municipalityTicket,
  });

  Report copyWith({
    String? id,
    String? title,
    String? description,
    String? category,
    String? severity,
    String? location,
    String? image,
    List<String>? images,
    int? likes,
    int? comments,
    int? views,
    String? authorId,
    String? authorName,
    String? createdAt,
    Coordinates? coordinates,
    bool? isLiked,
    String? status,
    String? municipalityTicket,
  }) {
    return Report(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      severity: severity ?? this.severity,
      location: location ?? this.location,
      image: image ?? this.image,
      images: images ?? this.images,
      likes: likes ?? this.likes,
      comments: comments ?? this.comments,
      views: views ?? this.views,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      createdAt: createdAt ?? this.createdAt,
      coordinates: coordinates ?? this.coordinates,
      isLiked: isLiked ?? this.isLiked,
      status: status ?? this.status,
      municipalityTicket: municipalityTicket ?? this.municipalityTicket,
    );
  }
}
