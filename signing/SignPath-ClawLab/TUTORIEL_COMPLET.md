# Tutoriel complet — signature ClawLab avec SignPath Foundation

Ce guide mène de l’état actuel jusqu’à une première release 3.0.1 signée,
horodatée, attestée et vérifiée. Les opérations de compte doivent être faites
par le mainteneur : personne ne doit recevoir son mot de passe, son code MFA ou
son jeton API.

## 0. Ce qui est déjà prêt

Le dépôt contient désormais :

- un build déterministe du helper natif ;
- un compilateur Roslyn 4.14.0 épinglé par version et SHA-256, dont la signature
  Microsoft est vérifiée avant exécution ;
- une création de ZIP déterministe ;
- un périmètre SignPath fermé à 22 fichiers de runtime ClawLab ;
- une vérification obligatoire de chaque signature et horodatage après retour
  de SignPath ;
- un manifeste interne créé seulement après signature ;
- un checksum public et une attestation de provenance GitHub ;
- un arrêt d’urgence global avec `SIGNPATH_ENABLED=false`.

Le test local complet a validé le build et les suites PowerShell 5.1/7. Il ne
peut pas produire une vraie signature : seul SignPath peut le faire après
acceptation du projet.

La release 3.0.0 ne doit jamais être remplacée. Elle reste l’archive historique
non signée déjà publiée. La première candidate signée est 3.0.1.

## 1. Comprendre la signature obtenue

SignPath Foundation fournit gratuitement le certificat aux projets open source
acceptés. La clé privée est créée et conservée dans son HSM : aucun fichier PFX
n’est téléchargé et aucune clé privée n’entre dans le dépôt ou le PC du
mainteneur.

Dans Windows, le champ éditeur d’un fichier signé indiquera
`SignPath Foundation`, pas `ClawLab`. Les métadonnées internes de l’exécutable
restent `ProductName: MSI Claw Intel VRR Range Fix` et `CompanyName: ClawLab`.

Une signature valide prouve l’identité du détenteur du certificat et
l’intégrité des octets depuis la signature. Elle n’est pas une garantie que
SmartScreen ne montrera jamais d’avertissement : la réputation SmartScreen est
un mécanisme distinct qui peut demander du temps et des téléchargements réels.

## 2. Préparer les deux comptes

Avant l’inscription :

1. Activer la double authentification sur le compte GitHub `Zendo-GIT`.
2. Enregistrer les codes de récupération hors ligne.
3. Vérifier que le dépôt, la licence MIT, la release 3.0.0, la documentation de
   sécurité, de restauration et de confidentialité sont publics.
4. Publier le présent kit et vérifier que le lien public vers
   `CODE_SIGNING_POLICY.md` fonctionne.
5. Ne publier ni prénom privé, ni adresse e-mail privée, ni numéro de téléphone,
   ni jeton, ni secret. Le formulaire SignPath peut recevoir les coordonnées
   privées nécessaires ; elles ne doivent pas être copiées dans GitHub.

## 3. Envoyer la candidature SignPath Foundation

1. Ouvrir <https://signpath.org/apply>.
2. Lire les conditions actuelles sur <https://signpath.org/terms.html>.
3. Remplir les champs d’identité/contact directement dans le formulaire.
4. Utiliser les textes prêts dans
   [CANDIDATURE_SIGNPATH.md](CANDIDATURE_SIGNPATH.md) pour le projet, la
   justification, le périmètre, le build, la confidentialité et les rôles.
5. Relire avant envoi : les affirmations doivent décrire l’état réellement
   publié du dépôt, pas une intention future.
6. Envoyer et conserver l’accusé de réception hors du dépôt si celui-ci contient
   des données privées.

Le dépôt contient plusieurs projets MIT. La demande porte uniquement sur
`utilities/msi-claw-8-intel-vrr-range-fix`. Si SignPath pose la question,
répondre de manière transparente : aucun autre projet et aucun fichier tiers ne
peut entrer dans la configuration de signature. Ne masquer aucune partie du
dépôt. Si SignPath exige finalement un dépôt dédié, migrer la même source et son
historique proprement avant de modifier l’URL de confiance ; ne dupliquer ni
signer manuellement une archive.

## 4. Après acceptation : créer l’organisation et le projet

Suivre le parcours d’onboarding reçu de SignPath, puis :

1. Activer immédiatement la MFA SignPath.
2. Ajouter le Trusted Build System prédéfini `GitHub.com` à l’organisation
   SignPath.
3. Autoriser l’application GitHub officielle SignPath uniquement sur le dépôt
   `Zendo-GIT/Intel-Handheld-and-ARC-GPU-laboratory` si l’onboarding le demande.
4. Créer/lier le projet avec le nom
   `ClawLab MSI Claw Intel VRR Range Fix` et, si le slug est libre,
   `clawlab-vrr`.
5. Définir le dépôt canonique exact et activer la vérification d’origine pour
   la politique de production.
6. Créer ou utiliser une politique de test et une politique de release. Noter
   leurs slugs exacts ; les valeurs proposées sont `test-signing` et
   `release-signing`.
7. Exiger l’approbation manuelle pour chaque demande de production. C’est aussi
   une exigence de SignPath Foundation.

Ne recopier aucune valeur secrète dans un fichier Markdown ou une issue.

## 5. Importer la configuration d’artefact

Dans le projet SignPath, créer une Artifact Configuration avec le slug exact
`clawlab-vrr-release`, puis coller le contenu de :

```text
.signpath/artifact-configurations/clawlab-vrr-release.xml
```

Cette configuration a déjà été validée contre le XSD officiel SignPath v1. Elle
représente deux niveaux ZIP : le ZIP automatique de `actions/upload-artifact`,
puis `ClawLab-VRR-Signing-Bundle.zip`.

Elle doit conserver :

- un seul helper PE et ses métadonnées exactes ;
- exactement 18 fichiers PowerShell ;
- exactement trois fichiers VBScript ;
- SHA-256 pour toutes les signatures Authenticode ;
- le paramètre `version` fourni par le workflow.

Ne pas remplacer les comptes exacts par `unbounded`. Un nouveau script légitime
doit provoquer un échec volontaire jusqu’à ce que le code, les tests, le XML et
la politique soient révisés ensemble.

## 6. Configurer GitHub

Suivre [CONFIGURATION_GITHUB.md](CONFIGURATION_GITHUB.md) sans abréger les noms.

Résumé des valeurs non secrètes :

```text
SIGNPATH_ENABLED=false
SIGNPATH_ORGANIZATION_ID=<identifiant fourni par SignPath>
SIGNPATH_PROJECT_SLUG=clawlab-vrr
SIGNPATH_TEST_POLICY_SLUG=test-signing
SIGNPATH_RELEASE_POLICY_SLUG=release-signing
SIGNPATH_TEST_EXPECTED_SIGNER=<Common Name exact du certificat de test>
SIGNPATH_TEST_CERTIFICATE_THUMBPRINT=<empreinte SHA-1 exacte sur 40 hex>
CLAWLAB_PUBLISH_SIGNED_RELEASE=false
```

Secret unique :

```text
SIGNPATH_API_TOKEN=<jeton de soumission SignPath>
```

Le jeton doit avoir seulement le droit de soumettre une demande pour ce projet
et ces politiques. L’approbation de production reste distincte. Ne pas créer de
`SIGNPATH_EXTENDED_VERIFICATION_TOKEN` : l’action officielle v2 actuelle ne
déclare pas cette entrée.

Lorsque tout est réellement configuré, passer `SIGNPATH_ENABLED` à `true`.

## 7. Protéger les sources et les tags

Dans **GitHub → Settings → Rules → Rulesets** :

1. Créer une règle active sur `master` qui bloque au minimum le force-push et la
   suppression, et impose le contrôle de validation existant.
2. Créer une règle active sur les tags `claw-vrr-v*` qui bloque leur mise à jour
   et leur suppression.
3. Protéger spécialement les chemins listés dans `.github/CODEOWNERS`.

Le projet a aujourd’hui un seul mainteneur. Ne pas inventer une seconde personne
et ne pas activer une règle d’approbation impossible à satisfaire. Si un vrai
second mainteneur de confiance rejoint le projet, séparer alors révision et
approbation dans la politique publique.

## 8. Faire le premier test de signature

Le test manuel ne crée pas de tag et sélectionne la politique de test.

1. Ouvrir l’onglet **Actions** du dépôt.
2. Choisir **ClawLab VRR signed release**.
3. Cliquer **Run workflow**.
4. Branche : `master`.
5. Version : la version exacte actuellement déclarée dans les sources,
   donc `3.0.0` pour le test d’onboarding actuel.
6. Lancer le workflow.

Contrôler dans les logs :

- compilateur signé par Microsoft ;
- helper déterministe `True` ;
- tous les tests PS5.1 et PS7 verts ;
- `SignableFiles = 22` ;
- soumission avec la politique de test ;
- certificat de test correspondant exactement au Common Name et à l’empreinte
  épinglés ;
- classification `TEST_CERTIFICATE_NOT_FOR_DISTRIBUTION` ;
- aucune création de ZIP final, aucune attestation de production et aucune
  publication GitHub Release.

Si SignPath demande une approbation de test, ouvrir la demande depuis son
interface et comparer avant d’approuver : dépôt, commit, workflow, version,
configuration `clawlab-vrr-release`, politique et origine GitHub. Un décalage
signifie **refuser**, pas corriger à la volée.

À la fin, télécharger l’artefact Actions nommé
`clawlab-vrr-3.0.0-test-signed-NOT-FOR-DISTRIBUTION` dans un nouveau dossier.
Il contient :

```text
ClawLab-VRR-Signing-Bundle.zip
TEST_SIGNATURE_VERIFICATION.json
```

## 9. Vérifier le test signé

Le certificat de test SignPath est normalement auto-signé et non approuvé par
Windows. C’est volontaire : son artefact ne doit jamais atteindre les
utilisateurs. On vérifie sa signature, son identité et son empreinte exacte,
mais on ne fabrique pas un faux ZIP de production autour de lui.

Depuis la racine du dépôt, adapter les chemins et reprendre les deux valeurs du
certificat de test :

```powershell
.\signing\SignPath-ClawLab\scripts\Verify-SignPathTestBundle.ps1 `
  -SignedBundlePath 'C:\CHEMIN\ClawLab-VRR-Signing-Bundle.zip' `
  -Version '3.0.0' `
  -ExpectedSigner '<Common Name exact>' `
  -ExpectedThumbprint '<40 caractères hexadécimaux>'
```

Le script vérifie :

- l’absence de traversée de chemin ou de doublon dans le ZIP ;
- les 22 signatures Authenticode ;
- le Common Name et l’empreinte exacte du certificat de test ;
- l’horodatage de chaque signature.

Contrôle ponctuel d’un fichier extrait :

```powershell
Get-AuthenticodeSignature `
  '.\MSI-Claw-Intel-VRR-Range-Fix\scripts\ClawLab-Cursor-Refresh-Helper.exe' |
  Format-List Status,StatusMessage,SignerCertificate,TimeStamperCertificate
```

Le statut peut être `UnknownError` uniquement parce que la racine auto-signée
du certificat de test n’est pas approuvée. `NotSigned`, `HashMismatch`, un nom
différent ou une empreinte différente sont toujours refusés. La présence seule
d’un certificat ne suffit pas.

Ne publier jamais l’artefact de test comme release de production.

Lorsque les sources auront réellement été passées à 3.0.1, refaire ce test
manuel avec `3.0.1` sur le commit candidat. Noter le SHA-256 du bundle non signé.
Le build de production du même commit doit reproduire ce hash avant approbation.

## 10. Préparer la vraie 3.0.1

Avant le tag :

1. Finir le correctif et ses notes sans modifier l’archive 3.0.0.
2. Mettre la version 3.0.1 partout où le builder l’exige.
3. Exécuter la validation complète du dépôt.
4. Effectuer un test réel d’installation, de status, de redémarrage et de
   restauration sur le matériel de référence.
5. Vérifier le diff des fichiers sensibles : workflow, `.signpath`, builder,
   bootstrap du compilateur, source du helper et finaliseur.
6. Fusionner le commit exact dans `master`.
7. Remplir une copie privée de
   [RELEASE_CHECKLIST_TEMPLATE.md](RELEASE_CHECKLIST_TEMPLATE.md).

## 11. Déclencher la signature de production

Depuis un clone propre synchronisé :

```powershell
git switch master
git pull --ff-only
git status --short
git tag -a claw-vrr-v3.0.1 -m "MSI Claw Intel VRR Range Fix 3.0.1"
git push origin claw-vrr-v3.0.1
```

`git status --short` doit être vide avant le tag. Le push déclenche le workflow
de production. Celui-ci vérifie que le tag a le format exact et que son commit
est atteignable depuis `master` ou `main`.

Dans SignPath, comparer et noter :

- l’URL du workflow GitHub ;
- le dépôt et le commit ;
- le tag et la version ;
- la politique `release-signing` ;
- la configuration `clawlab-vrr-release` ;
- le périmètre 1 EXE / 18 PS1 / 3 VBS ;
- le SHA-256 du bundle non signé, qui doit être identique à celui du test de la
  même 3.0.1 et du même commit.

Approuver seulement si tout correspond. Le jeton de soumission ne doit pas
pouvoir remplacer cette décision humaine.

## 12. Publier la release GitHub

Pendant les premières releases, conserver
`CLAWLAB_PUBLISH_SIGNED_RELEASE=false`.

1. Attendre la fin verte du workflow.
2. Télécharger l’artefact signé Actions.
3. Exécuter dans un dossier propre la vérification de production suivante, en
   adaptant les chemins :

   ```powershell
   .\signing\SignPath-ClawLab\scripts\Verify-SignedRelease.ps1 `
     -ReleasePath 'C:\CHEMIN\MSI-Claw-Intel-VRR-Range-Fix-3.0.1.zip' `
     -ChecksumPath 'C:\CHEMIN\MSI-Claw-Intel-VRR-Range-Fix-3.0.1.zip.sha256.txt' `
     -VerifyGitHubAttestation
   ```

   Ce contrôle de production exige une chaîne Windows `Valid`, l’éditeur exact
   `SignPath Foundation`, les 22 horodatages, le manifeste, le checksum et
   l’attestation du dépôt.
4. Sur GitHub, créer une nouvelle Release à partir du tag existant
   `claw-vrr-v3.0.1`.
5. Utiliser le titre et les notes de release validés.
6. Ajouter uniquement le ZIP signé et son fichier `.sha256.txt`.
7. Mentionner honnêtement :
   `Free code signing provided by SignPath.io, certificate by SignPath Foundation.`
8. Publier.
9. Retélécharger les deux fichiers depuis la page publique et refaire la
   vérification complète, attestation comprise.

`SIGNATURE_VERIFICATION.json` est un artefact de contrôle Actions. Il peut être
archivé avec le dossier de release ; il n’est pas indispensable au téléchargement
normal si le ZIP, le checksum, l’attestation et la politique sont publics.

## 13. Comprendre le manifeste après signature

Authenticode modifie le contenu des EXE, PS1 et VBS. Un manifeste calculé avant
signature serait donc faux. Le pipeline suit cet ordre obligatoire :

```text
source publique
→ build et tests déterministes
→ ZIP de signature sans FILES_SHA256.txt
→ SignPath modifie les 22 fichiers
→ vérification des signatures et horodatages
→ création de FILES_SHA256.txt
→ ZIP final déterministe
→ checksum et attestation GitHub
→ vérification humaine
→ publication
```

Le finaliseur refuse un manifeste prématuré, une signature absente, un éditeur
inattendu, un horodatage absent, un exécutable supplémentaire ou une version
incorrecte.

## 14. Mise à jour du compilateur ou d’une GitHub Action

Ne jamais mettre une dépendance à jour seulement parce qu’une version existe.

Pour Roslyn :

1. choisir une version officielle compatible .NET Framework ;
2. relever le SHA-256 du `.nupkg` exact ;
3. vérifier la signature Microsoft de `csc.exe` ;
4. mettre à jour version, URL et SHA dans `Install-PinnedRoslyn.ps1` ;
5. refaire deux compilations dans des chemins différents ;
6. refaire tout `Test-SignPathKit.ps1 -IncludeBuild` ;
7. faire réviser la modification comme changement de frontière de confiance.

Pour une Action GitHub : examiner le dépôt et le changelog officiels, puis
épingler le nouveau commit SHA complet. Ne jamais utiliser `@main` ou une branche
flottante dans le workflow de signature.

## 15. Defender et SmartScreen

Ne soumettre un fichier à Microsoft comme faux positif que s’il est réellement
détecté et après avoir vérifié qu’il s’agit exactement du ZIP public signé.
Conserver le nom de détection, la version Defender, le SHA-256 et l’URL de la
release. Une signature ne justifie pas de désactiver Defender et le logiciel ne
doit jamais automatiser une exclusion antivirus.

Si SmartScreen affiche encore un avertissement avec une signature valide,
vérifier d’abord l’éditeur, l’horodatage et le hash. La réputation peut ne pas
être immédiate ; ne changer ni certificat ni nom de fichier à chaque
téléchargement pour tenter de la forcer.

## 16. Arrêt d’urgence

En cas de doute sur un compte, un token, une demande ou un fichier signé :

1. mettre `SIGNPATH_ENABLED=false` dans les variables GitHub ;
2. révoquer le jeton API SignPath ;
3. ne plus approuver ni publier ;
4. conserver commit, tag, hashes, URL du workflow et ID de demande ;
5. ouvrir une Security Advisory GitHub privée ;
6. prévenir SignPath si une utilisation abusive du certificat est possible ;
7. identifier tous les artefacts affectés ;
8. publier un avis explicite et une nouvelle version corrigée — jamais un
   remplacement silencieux.

## 17. Test local du kit

Contrôle rapide, sans appeler SignPath :

```powershell
.\signing\SignPath-ClawLab\scripts\Test-SignPathKit.ps1
```

Contrôle d’intégration complet avec téléchargement/vérification du compilateur,
double build et création d’un bundle temporaire :

```powershell
.\signing\SignPath-ClawLab\scripts\Test-SignPathKit.ps1 -IncludeBuild
```

Ce test ne signe rien, ne publie rien et n’altère pas la release 3.0.0. Une
signature réelle reste impossible tant que SignPath Foundation n’a pas accepté
et configuré le projet.
