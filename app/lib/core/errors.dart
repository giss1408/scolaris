import 'package:dio/dio.dart';

import 'net_error.dart';

/// A server answer of the form {"detail": "code"} (or an auth/network failure) turned into something a person can read.
class AppError implements Exception {
  AppError(this.code, {this.status, this.message});
  final String code;
  final int? status;

  /// A ready-to-read sentence from the server (scheduling conflicts say WHICH class, teacher or room clashes).
  final String? message;
  bool get isForbidden => status == 403;
  bool get needsStepUp => code == 'step_up_required' || code == 'session_ended';
  @override
  String toString() => 'AppError($code)';
}

AppError mapError(Object error) {
  if (error is AppError) return error;
  if (error is DioException) {
    final data = error.response?.data;
    final status = error.response?.statusCode;
    if (data is Map && data['detail'] is String) return AppError(data['detail'] as String, status: status, message: data['message'] as String?);
    if (error.type == DioExceptionType.connectionError || isSocketError(error.error)) return AppError('offline', status: status);
    if (error.type == DioExceptionType.connectionTimeout || error.type == DioExceptionType.receiveTimeout || error.type == DioExceptionType.sendTimeout) {
      return AppError('timeout', status: status);
    }
    if (status != null && status >= 500) return AppError('server', status: status);
    if (status == 422) return AppError('invalid_input', status: status);
  }
  return AppError('unknown');
}

/// The ONE place raw errors become text. Never show `e.toString()`.
String userMessage(Object error) {
  final e = mapError(error);
  const serverSentence = {'school_blocked', 'color_format', 'color_too_light', 'student_number_format', 'no_school_that_day', 'day_off', 'no_school_day_left', 'free_days_overlap', 'free_days_too_long', 'label_required', 'session_cancelled', 'only_today', 'date_in_the_future', 'date_too_old', 'day_out_of_range', 'no_school_on_sunday', 'image_too_large', 'image_format', 'image_size', 'reminders_required', 'final_notice_required', 'block_date_not_reached', 'block_date_too_soon', 'reminder_first', 'not_late', 'no_subscription', 'substitute_is_the_teacher', 'not_an_active_teacher', 'class_overlap', 'teacher_busy', 'room_busy', 'end_before_start', 'teacher_not_assigned', 'date_not_that_weekday', 'date_in_the_past', 'course_already_over', 'outside_school_year', 'note_required', 'session_already_cancelled'};
  if (serverSentence.contains(e.code) && e.message != null) return e.message!;
  return switch (e.code) {
    'offline' => 'Pas de connexion. Vérifiez votre réseau et réessayez.',
    'timeout' => 'Le serveur met trop de temps à répondre. Réessayez.',
    'server' => 'Un problème est survenu de notre côté. Réessayez dans un instant.',
    'invalid_credentials' => 'Numéro ou mot de passe incorrect.',
    'not_activated' => "Ce compte n'est pas encore activé. Utilisez le code reçu par WhatsApp.",
    'invalid_code' => 'Code incorrect ou expiré.',
    'weak_password' => 'Mot de passe trop faible : au moins 10 caractères, avec des lettres et des chiffres.',
    'session_expired' => 'Votre session a expiré. Connectez-vous à nouveau.',
    'too_many_attempts' || 'rate_limited' => 'Trop de tentatives. Patientez quelques minutes.',
    'not_staff' || 'wrong_app' || 'forbidden_role' => "Ce compte n'a pas accès à Scolaris pour le personnel.",
    'password_change_required' => 'Vous devez d\'abord choisir un nouveau mot de passe.',
    'step_up_required' => 'Confirmez votre mot de passe pour continuer.',
    'session_ended' => 'Votre session a pris fin. Reconnectez-vous.',
    'phone_invalid' => 'Numéro invalide : 10 chiffres (07, 05 ou 01).',
    'phone_taken' => 'Ce numéro est déjà utilisé.',
    'already_active' => 'Ce compte est déjà activé.',
    'not_active' => "Ce compte n'est pas actif.",
    'request_closed' => "Cette demande n'est plus à traiter.",
    'auth_unreachable' || 'auth_refused' || 'auth_not_configured' => "Le compte n'a pas pu être créé au service de connexion. Réessayez.",
    'student_number_taken' => "Ce numéro d'élève est déjà utilisé.",
    'matricule_already_used' => 'Ce matricule est déjà utilisé par un autre élève.',
    'reference_required' => "La référence de l'opérateur est obligatoire pour ce moyen de paiement.",
    'already_cancelled' => 'Ce paiement est déjà annulé.',
    'fees_locked_by_payments' => 'Les frais de ce niveau ne peuvent plus être modifiés : des paiements ont déjà été reçus.',
    'discount_exceeds_total' => 'La réduction dépasse le montant dû.',
    'option_not_offered' => "Ce service n'est pas proposé pour cette classe.",
    'classroom_exists' => 'Une classe porte déjà ce nom.',
    'year_exists' => 'Cette année scolaire existe déjà.',
    'class_overlap' => 'Ce créneau chevauche un autre cours de la classe.',
    'teacher_busy' => "L'enseignant(e) a déjà un cours à ce moment.",
    'room_busy' => 'Cette salle est déjà prise à ce moment.',
    'end_before_start' => "L'heure de fin doit être après l'heure de début.",
    'teacher_not_assigned' => "Cet enseignant n'est pas affecté à cette classe pour cette matière.",
    'date_not_that_weekday' => "Cette date ne correspond pas au jour de ce cours.",
    'date_in_the_past' => 'Cette date est passée.',
    'course_already_over' => 'Ce cours est déjà terminé.',
    'outside_school_year' => "Cette date est hors de l'année scolaire.",
    'note_required' => 'Précisez le motif.',
    'session_already_cancelled' => 'Cette séance est déjà annulée.',
    'not_your_course' => 'Vous ne pouvez annuler que vos propres cours.',
    'school_blocked' => "L'accès de votre établissement est suspendu. Contactez la direction.",
    'session_cancelled' => 'Ce cours est annulé.',
    'only_today' => "Vous pouvez faire l'appel d'aujourd'hui seulement.",
    'date_in_the_future' => "Ce cours n'a pas encore eu lieu.",
    'day_out_of_range' => 'Choisissez un jour entre les 3 derniers jours et les 14 prochains.',
    'no_school_on_sunday' => "Il n'y a pas classe le dimanche.",
    'image_too_large' => "L'image est trop lourde (512 Ko maximum).",
    'image_format' => 'Utilisez une image PNG ou JPEG.',
    'image_size' => "L'image est trop petite ou trop grande.",
    'totp_required' => "Le code d'authentification est obligatoire.",
    'not_late' => "Cette école n'est pas en retard de paiement.",
    'reminders_required' => "Envoyez d'abord des rappels dans l'application.",
    'final_notice_required' => "Envoyez d'abord le dernier avis avec la date de suspension.",
    'block_date_not_reached' => "La date de suspension annoncée n'est pas encore arrivée.",
    'block_date_too_soon' => 'La date de suspension doit être au moins 7 jours plus tard.',
    'reminder_first' => "Envoyez d'abord un rappel avant le dernier avis.",
    'no_subscription' => "Définissez d'abord l'abonnement de cette école.",
    'not_platform_admin' => "Ce compte n'est pas de l'équipe Scolaris.",
    'invalid_input' => 'Vérifiez les informations saisies.',
    _ => e.isForbidden ? 'Cette action n\'est pas disponible pour votre fonction.' : 'Une erreur est survenue. Réessayez.',
  };
}
