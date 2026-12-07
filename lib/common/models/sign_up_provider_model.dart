class SignUpProviderModel {
  String? id;
  String? companyName;

  SignUpProviderModel({this.id, this.companyName});

  SignUpProviderModel.fromJson(Map<String, dynamic> json) {
    id = json['id']?.toString();
    companyName = json['company_name']?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['company_name'] = companyName;
    return data;
  }
}
