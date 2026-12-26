class Validators {
  static String? name(String? value) {
    final text = value?.trim() ?? '';
    if (text.length < 2) return 'Le nom doit contenir au moins 2 caractères';
    if (text.length > 100) return 'Le nom ne peut pas dépasser 100 caractères';
    return null;
  }

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Veuillez saisir votre email';
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(text)) return 'Adresse email invalide';
    return null;
  }

  static String? password(String? value) {
    final text = value ?? '';
    if (text.length < 6) {
      return 'Le mot de passe doit contenir au moins 6 caractères';
    }
    if (text.length > 72) {
      return 'Le mot de passe ne peut pas dépasser 72 caractères';
    }
    return null;
  }

  static String? optionalPassword(String? value) {
    if (value == null || value.isEmpty) return null;
    return password(value);
  }

  
  static String? specialty(String? value) {
    final text = value?.trim() ?? '';
    if (text.length < 2) return 'Au moins 2 caractères';
    if (text.length > 100) return '100 caractères maximum';
    return null;
  }

  static String? durationMin(String? value) {
    final n = int.tryParse((value ?? '').trim());
    if (n == null) return 'Entrez un nombre';
    if (n < 5 || n > 120) return 'Entre 5 et 120 minutes';
    return null;
  }
}