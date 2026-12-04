# Scolaris: first steps and help questions (design)

Date: 2026-12-04. Status: built. The owner asked for "the best choice for people not at ease with IT, in Africa"; the changes this led to
are listed under "As built", which wins over the text below it.

## As built
- Questions are written as goals ("Créer une classe"), answers have at most four short steps.
- "Aide", icon and word, on every role's first screen. No one-time banner, no "Profil" row, nothing to hide or remember on the device.
- The card shows one button: the next step. Needed: classes, fees, pupils, team. Subjects and WhatsApp number are optional. It goes when the four are done.
- Until the first pupil is enrolled the director sees only the card, not the money figures.
- "Ajouter le contact d'un parent" became "Appeler un parent": contacts are only entered at enrolment. Parents have no password question (no such screen).
- A button to write to the Scolaris team on WhatsApp appears only in builds given `SUPPORT_WHATSAPP`; parents are sent to the school.

## Why
People land on their first screen and do not know what to do next. A new director sees a money dashboard full of zeros; "Encaisser" and
"Nouvel élève" lead nowhere until classes exist; the setup screens are under "Profil".

## Goals
- A new director always sees the next thing to do, one tap away.
- Every role can open a list of questions and get a short answer with a button to the right screen.

Not goals: free typing, an AI model, WhatsApp or any messaging channel, help before sign-in, help for the Scolaris team.

## Approaches
1. A "Premiers pas" card only. Smallest; answers no questions.
2. **Chosen by the owner:** the card plus a help screen with ready-made questions. Free, no data leaves the server, answers cannot be invented.
3. The card plus an AI assistant. Free typing, but costs per question, sends text to another company and can be wrong. Can be added later on top of 2.

## 1. "Premiers pas" card (director)
At the top of the home screen, ticked from real data, with a "Commencer" button on the next open step. Steps in this order:

| Step | Done when | Opens |
|---|---|---|
| Créer vos classes | the current year has a class | Classes |
| Fixer les frais de scolarité | a level that has a class has fees | Frais de scolarité |
| Inscrire les élèves | a pupil is enrolled this year | Nouvel élève |
| Ajouter votre équipe | an active staff member besides the director | Équipe |
| Ajouter les matières | a subject exists | Matières et coefficients |
| Numéro WhatsApp de l'école (facultatif) | the number is set | Profil, number sheet |

It disappears when the required steps are done. The director can hide it earlier; it can be found again in "Aide".

Secretary, accountant, teacher and parent get no checklist (their work cannot be "ticked off"): a one-time banner "Besoin d'aide pour
démarrer ?" that opens "Aide".

## 2. "Aide" screen
A "?" button on each role's first screen and a row in "Profil". A list of questions; tapping one unfolds the answer (a few short steps) and a
button that opens the screen. Each role sees only what it may do.

**Directeur / directrice**
1. Par où commencer ?
2. Comment créer une classe ?
3. Comment fixer les frais de scolarité ?
4. Comment inscrire un élève ?
5. Comment ajouter un membre de l'équipe ?
6. Pourquoi un membre de l'équipe ne peut-il pas encore se connecter ?
7. Comment affecter un enseignant à une classe ?
8. Comment encaisser un paiement et donner le reçu ?
9. Qui n'a pas payé, et comment le relancer ?
10. Où payer mon abonnement Scolaris ?

**Secrétaire**
1. Comment inscrire un élève ?
2. Comment ajouter le contact d'un parent ?
3. Comment faire l'appel ?
4. Comment construire l'emploi du temps ?
5. Comment annuler un cours et nommer un remplaçant ?
6. Comment envoyer les messages aux familles ?

**Comptable**
1. Comment encaisser un paiement ?
2. Comment retrouver ou partager un reçu ?
3. Qui n'a pas payé ?
4. Comment relancer une famille ?
5. J'ai saisi un paiement par erreur : que faire ?

**Enseignant(e)**
1. Où voir mes cours de la semaine ?
2. Comment faire l'appel ?
3. Comment créer une évaluation et saisir les notes ?
4. Je serai absent(e) : comment annuler un cours ?
5. Pourquoi une classe n'apparaît-elle pas ?

**Parent**
1. Combien reste-t-il à payer ?
2. Où trouver les reçus ?
3. Où voir les notes et le bulletin ?
4. Comment signaler une absence ?
5. Où voir l'emploi du temps ?
6. Pourquoi je ne vois pas mon enfant ?

**Everyone:** Comment changer mon mot de passe ? (parents: only if the screen offers it; checked during the build.)

## How
- Server: `GET /v1/setup-status` (director of that school only) returns what the checklist needs. No migration.
- App: questions and answers in one file in the app, in French. Hiding the card or banner is remembered on the device.
- Answers are written from what each screen really does; a test checks that every button leads to an existing screen the role may open.
- Changing a text needs a new release of the app (for the website, a redeploy).

## Left to the builder
Wording of the answers (the owner reviews them), layout details, where the device remembers "hidden".

## Constraints
Separate branch (`platform/first-steps-help`), tests first, one browser journey at the end, nothing deployed without the owner's yes.
