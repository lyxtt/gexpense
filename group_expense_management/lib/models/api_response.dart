class ApiResponse<T>{
  final bool isSuccess;
  final T? data;
  final String? error;
  final String? message;

  ApiResponse({
    required this.isSuccess,
    this.data,
    this.error,
    this.message
  });
  factory ApiResponse.fromJson(Map<String, dynamic> json, T Function(dynamic) fromJsonT){
    return ApiResponse<T>(
      isSuccess: json['isSuccess'] ?? false,
      data: json['data'] != null ? fromJsonT(json['data']) : null,
      error: json['error'],
      message: json['message']
    );
  }
}