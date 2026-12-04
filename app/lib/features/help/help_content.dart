/// The questions of "Aide", written as what the person wants to do, in everyday French. Each answer says what to touch, in order, with the
/// words that are on the screen: change a label in the app, change it here.
class HelpItem {
  const HelpItem(this.question, this.steps, {this.route, this.tab, this.feature});
  final String question;
  final List<String> steps;

  /// Where "M'y emmener" goes: a screen of its own, or one of the bottom tabs. Neither: the answer is all there is.
  final String? route, tab;

  /// Shown only while the server has this feature switched on.
  final String? feature;
}

const _password = HelpItem('Changer mon mot de passe', ['Touchez « Profil » en bas.', 'Touchez « Changer mon mot de passe ».', 'Tapez l’ancien mot de passe, puis le nouveau.'], tab: 'Profil');

const _director = [
  HelpItem('Par où commencer ?', ['Allez sur « Accueil ».', 'La case « Premiers pas » montre ce qu’il faut faire maintenant.', 'Touchez son gros bouton.'], tab: 'Accueil'),
  HelpItem('Créer une classe', ['Touchez « Ajouter une classe ».', 'Choisissez le niveau et donnez un nom (exemple : CM2 A).', 'Touchez « Enregistrer ».'], route: '/classes'),
  HelpItem('Fixer les frais de scolarité', ['Choisissez le niveau.', 'Touchez « Ajouter une ligne » : le nom, le montant et la date limite.', 'Touchez « Enregistrer ».'], route: '/fees'),
  HelpItem('Inscrire un élève', ['Écrivez le nom et les prénoms.', 'Écrivez le nom et le numéro du parent.', 'Choisissez la classe.', 'Touchez « Inscrire l’élève ».'], route: '/students/new'),
  HelpItem('Ajouter une personne à mon équipe', ['Touchez « Ajouter un membre ».', 'Écrivez son nom, son numéro WhatsApp et choisissez son rôle.', 'L’équipe Scolaris lui enverra un code.'], route: '/team'),
  HelpItem('Un membre de mon équipe n’arrive pas à se connecter', ['Il doit d’abord recevoir un code de l’équipe Scolaris sur WhatsApp.', 'Sur la page de connexion, il touche « J’ai reçu un code d’activation ».', 'Il écrit son numéro, le code, et choisit son mot de passe.']),
  HelpItem('Donner une classe à un enseignant', ['Touchez la classe.', 'Touchez « Affecter un enseignant » et choisissez la matière.', 'Touchez « Enregistrer ».'], route: '/classes'),
  HelpItem('Encaisser un paiement et donner le reçu', ['Touchez l’élève dans la liste.', 'Touchez « Encaisser ».', 'Écrivez le montant et choisissez le moyen de paiement.', 'Sur le reçu, touchez « Partager ».'], tab: 'Élèves'),
  HelpItem('Voir qui n’a pas payé et relancer', ['La liste montre les familles en retard.', 'Appelez ou écrivez à la famille avec les boutons.', '« Relances », en haut, prépare les messages.'], tab: 'Impayés'),
  HelpItem('Payer mon abonnement Scolaris', ['La page montre le montant et les numéros de paiement.', 'Payez par Mobile Money en indiquant la référence affichée.'], route: '/billing'),
  _password,
];

const _secretary = [
  HelpItem('Inscrire un élève', ['Écrivez le nom et les prénoms.', 'Écrivez le nom et le numéro du parent.', 'Choisissez la classe.', 'Touchez « Inscrire l’élève ».'], route: '/students/new'),
  HelpItem('Appeler un parent', ['Cherchez l’élève et touchez son nom.', 'Sous « Contacts » se trouve le numéro du parent.', 'Touchez le bouton pour appeler ou pour WhatsApp.'], tab: 'Élèves'),
  HelpItem('Faire l’appel', ['Touchez la classe.', 'Touchez « Appel » en haut.', 'Marquez les absents et les retards.', 'Touchez « Enregistrer l’appel ».'], tab: 'Notes'),
  HelpItem('Préparer l’emploi du temps', ['Touchez la classe.', 'Touchez « Horaires » en haut.', 'Touchez « Ajouter un cours ».'], tab: 'Notes'),
  HelpItem('Annuler un cours ou nommer un remplaçant', ['Touchez la classe, puis « Horaires ».', 'Sous le cours, touchez « Annuler ce cours ».', 'Ensuite, touchez « Choisir un remplaçant ».'], tab: 'Notes'),
  HelpItem('Envoyer les messages aux familles', ['Touchez « Messages aux familles ».', 'Sous « À envoyer », touchez « Envoyer sur WhatsApp ».', 'Envoyez le message dans WhatsApp, puis confirmez.'], tab: 'Profil', feature: 'messages'),
  _password,
];

const _accountant = [
  HelpItem('Encaisser un paiement', ['Cherchez l’élève et touchez son nom.', 'Touchez « Encaisser ».', 'Écrivez le montant et choisissez le moyen de paiement.', 'Touchez « Encaisser » pour confirmer.'], tab: 'Élèves'),
  HelpItem('Retrouver et partager un reçu', ['Touchez l’élève.', 'Sous « Historique des paiements », touchez le paiement.', 'Touchez « Partager ».'], tab: 'Élèves'),
  HelpItem('Voir qui n’a pas payé', ['La liste montre les familles en retard, avec le montant.'], tab: 'Impayés'),
  HelpItem('Relancer une famille', ['Touchez « Relances » en haut.', 'Envoyez le message sur WhatsApp ou appelez.', 'Touchez « Marquer comme envoyé ».'], tab: 'Impayés'),
  HelpItem('J’ai saisi un paiement par erreur', ['Seul le directeur peut annuler un paiement.', 'Donnez-lui le numéro du reçu.']),
  _password,
];

const _teacher = [
  HelpItem('Voir mes cours de la semaine', ['Vos cours sont rangés jour par jour.'], tab: 'Horaires'),
  HelpItem('Faire l’appel de mon cours', ['Choisissez le jour d’aujourd’hui.', 'Sous le cours commencé, touchez « Faire l’appel ».', 'Marquez les absents, puis touchez « Enregistrer l’appel ».'], tab: 'Horaires'),
  HelpItem('Saisir des notes', ['Touchez la classe.', 'Touchez « Nouvelle évaluation » et enregistrez-la.', 'Touchez l’évaluation et écrivez les notes.'], tab: 'Notes'),
  HelpItem('Je serai absent : annuler un cours', ['Choisissez le jour.', 'Sous le cours, touchez « Annuler ce cours ».', 'Choisissez le motif et confirmez.'], tab: 'Horaires'),
  HelpItem('Une de mes classes n’apparaît pas', ['Le directeur doit vous donner cette classe.', 'Demandez-lui de vous « affecter » à la classe.']),
  _password,
];

// A parent's answers have no button: she is already on "Mes enfants" when she closes the help.
const _parent = [
  HelpItem('Combien me reste-t-il à payer ?', ['Sur « Mes enfants », « Reste à payer » est écrit sous chaque enfant.']),
  HelpItem('Voir mes reçus', ['Touchez votre enfant.', 'Descendez jusqu’à « Paiements et reçus ».']),
  HelpItem('Voir les notes et le bulletin', ['Touchez votre enfant.', 'Sous « Bulletin », choisissez la période.', 'Ouvrez le bulletin.']),
  HelpItem('Signaler une absence', ['Touchez votre enfant.', 'Touchez « Signaler une absence ».', 'Choisissez le jour et le motif.']),
  HelpItem('Voir l’emploi du temps', ['Touchez votre enfant.', 'Touchez « Emploi du temps ».']),
  HelpItem('Je ne vois pas mon enfant', ['L’école doit avoir enregistré votre numéro de téléphone.', 'Demandez au secrétariat de vérifier votre numéro.']),
];

/// A role this build does not know gets no answers rather than somebody else's.
List<HelpItem> helpFor(String role) => switch (role) {
      'director' => _director,
      'secretary' => _secretary,
      'accountant' => _accountant,
      'teacher' => _teacher,
      'parent' => _parent,
      _ => const [],
    };
