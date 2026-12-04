#!/usr/bin/env python3
"""Store listing text for extra languages, with Apple's limits and keyword-overlap checks.

Run: python3 store/localized_listings.py          (checks everything)
     python3 store/localized_listings.py --write  (writes store/listing-localized.md)
Limits: name 30, subtitle 30, keywords 100, promo 170, description 4000.
The app screens are English only; each description says so near the top, on purpose.
"""
import re
import sys

LOCALES = {
    "Spanish (Mexico)": dict(
        name="Murmur: Transcribir Audio",
        subtitle="Voz a texto, sin conexión",
        keywords="transcripción,dictado,whisper,notas,reunión,clase,entrevista,grabadora,subtítulos,ia,srt,privado",
        whatsnew="""• Selecciona varias notas para compartir o borrar
• Rehacer en el editor de transcripciones
• Las grabaciones largas siguen transcribiéndose al salir de la app (iOS 26)
• Resúmenes en todos los dispositivos: sin Apple Intelligence puedes descargar un modelo pequeño
• Elige tu idioma al empezar, más de 50 disponibles
• Puntuación hablada opcional: di «coma» o «nuevo párrafo»
• Comparte cualquier línea como imagen
• Transcribe de nuevo en otro idioma en iPhone, iPad y Mac""",
        promo="Transcribe reuniones, clases y notas de voz en tu dispositivo con Whisper. Sin cuenta, sin subir nada, sin internet. Prueba Pro 3 días gratis.",
        description="""Convierte voz en texto sin enviarla a ningún lado.

Murmur transcribe reuniones, clases, entrevistas y notas de voz. Graba o importa audio y video que ya tengas, y obtén una transcripción precisa con Whisper, que funciona directamente en tu dispositivo. Sin servidores y sin cuentas. Tu audio y tu texto nunca se suben a nuestros servidores, y Murmur funciona incluso en modo avión después de descargar una sola vez el modelo de voz.

Transcribe en más de 50 idiomas, entre ellos español e inglés. Las pantallas de la app están en inglés por ahora.

GRABA O IMPORTA
• Graba con un toque y marca los momentos importantes
• Importa desde Archivos, o videos desde Fotos, y transcribe varios a la vez
• Envía grabaciones desde tu Apple Watch y encuéntralas transcritas en tu iPhone
• Dicta la puntuación: di «coma», «punto» o «nuevo párrafo» y aparece el símbolo (solo inglés, opcional)

LEE, BUSCA Y CORRIGE
• Toca cualquier línea para reproducir desde ese momento
• Busca en todas tus notas y usa buscar y reemplazar en una transcripción
• Edita el texto, divide y une líneas, e indica quién habló, a mano o de forma automática (opcional, en el dispositivo)
• Agrega tus nombres y términos a un diccionario personal para que se escriban a tu manera

RESÚMENES PRIVADOS
• Resúmenes de reunión, clase o en viñetas, con tareas pendientes
• Se crean en tu dispositivo: con Apple Intelligence donde exista, o con un modelo pequeño que puedes descargar en los demás dispositivos

EXPORTA COMO QUIERAS
• Texto, Markdown, subtítulos (SRT) o audio
• Comparte con cualquier app o copia al portapapeles
• Convierte cualquier línea en una imagen para publicar

EN TODOS TUS DISPOSITIVOS
• iPhone, iPad, Mac y Apple Watch
• La sincronización con iCloud es opcional: mantiene tus notas, transcripciones, carpetas y diccionario al día en tu iCloud privado. Viene desactivada. El audio se queda en el dispositivo que lo grabó.
• En Mac: grabadora en la barra de menús y un atajo global para empezar a grabar desde cualquier app

PRIVADO POR DISEÑO
Sin analíticas. Sin anuncios. Sin rastreo. Murmur descarga su modelo de voz una vez y luego funciona sin conexión.

MURMUR PRO
Gratis: los primeros 2 minutos de cada nota. Pro desbloquea transcripciones completas, edición, exportación, buscar y reemplazar, y resúmenes de todo lo que grabes, incluidas notas anteriores.
• Anual, con 3 días de prueba gratis
• Mensual
• De por vida, un solo pago
Los precios se muestran en la app y varían según el país.
Las suscripciones se renuevan automáticamente a menos que las canceles al menos 24 horas antes de que termine el periodo. Adminístralas en Ajustes > tu ID de Apple > Suscripciones.

Términos de uso: https://murmur.netofficials.com/terms/
Política de privacidad: https://murmur.netofficials.com/privacy/""",
    ),
    "German": dict(
        name="Murmur: Sprache zu Text",
        subtitle="Transkription ohne Internet",
        keywords="diktieren,transkribieren,whisper,audio,notizen,meeting,vorlesung,interview,untertitel,ki,srt,memo",
        whatsnew="""• Mehrere Notizen auswählen, um sie zu teilen oder zu löschen
• Wiederholen im Transkript-Editor
• Lange Aufnahmen werden auch nach dem Verlassen der App transkribiert (iOS 26)
• Zusammenfassungen auf jedem Gerät: ohne Apple Intelligence lädst du ein kleines Modell
• Sprache zu Beginn wählen, über 50 verfügbar
• Optionale gesprochene Satzzeichen: „Komma“ oder „neuer Absatz“ sagen
• Jede Zeile als Bildkarte teilen
• In anderer Sprache erneut transkribieren, auf iPhone, iPad und Mac""",
        promo="Transkribiere Meetings, Vorlesungen und Sprachnotizen direkt auf deinem Gerät mit Whisper. Kein Konto, kein Upload, auch offline. Pro 3 Tage gratis testen.",
        description="""Sprache in Text umwandeln, ohne sie irgendwohin zu senden.

Murmur transkribiert Meetings, Vorlesungen, Interviews und Sprachnotizen. Nimm auf oder importiere vorhandene Audio- und Videodateien und erhalte eine genaue Transkription von Whisper, das direkt auf deinem Gerät läuft. Keine Server, keine Konten. Deine Aufnahmen und Texte werden nie zu uns hochgeladen, und Murmur funktioniert nach dem einmaligen Download des Sprachmodells sogar im Flugmodus.

Transkribiert in über 50 Sprachen, darunter Deutsch und Englisch. Die Oberfläche der App ist derzeit auf Englisch.

AUFNEHMEN ODER IMPORTIEREN
• Mit einem Tipp aufnehmen und wichtige Momente markieren
• Aus Dateien importieren, Videos aus Fotos, und gleich mehrere nacheinander abarbeiten
• Aufnahmen von der Apple Watch senden und fertig transkribiert auf dem iPhone finden
• Satzzeichen diktieren: „Komma“, „Punkt“ oder „neuer Absatz“ sagen und das Zeichen erscheint (nur Englisch, optional)

LESEN, SUCHEN, KORRIGIEREN
• Auf eine Zeile tippen und ab dieser Stelle abspielen
• Alle Notizen durchsuchen, in einer Transkription suchen und ersetzen
• Text bearbeiten, Zeilen teilen und zusammenführen, Sprecher benennen, von Hand oder automatisch (optional, auf dem Gerät)
• Eigene Namen und Fachbegriffe in ein Wörterbuch aufnehmen, damit sie richtig geschrieben werden

ZUSAMMENFASSUNGEN, DIE PRIVAT BLEIBEN
• Zusammenfassungen für Meetings, Vorlesungen oder als Stichpunkte, mit Aufgaben
• Auf deinem Gerät erstellt: mit Apple Intelligence, wo verfügbar, oder mit einem kleinen Modell, das du auf anderen Geräten laden kannst

EXPORT, WIE DU ES BRAUCHST
• Text, Markdown, Untertitel (SRT) oder Audio
• In jede App teilen oder direkt in die Zwischenablage kopieren
• Jede Zeile als Bildkarte zum Posten teilen

AUF ALLEN GERÄTEN
• iPhone, iPad, Mac und Apple Watch
• Optionale iCloud-Synchronisierung hält Notizen, Transkriptionen, Ordner und Wörterbuch über deinen privaten iCloud-Bereich aktuell. Sie ist standardmäßig aus. Audio bleibt auf dem Gerät, das es aufgenommen hat.
• Am Mac: Aufnahme aus der Menüleiste und ein globales Tastenkürzel, um aus jeder App aufzunehmen

PRIVAT VON GRUND AUF
Keine Analyse. Keine Werbung. Kein Tracking. Murmur lädt sein Sprachmodell einmal herunter und arbeitet danach offline.

MURMUR PRO
Kostenlos: die ersten 2 Minuten jeder Notiz. Pro schaltet vollständige Transkriptionen, Bearbeiten, Export, Suchen und Ersetzen sowie Zusammenfassungen für alles frei, was du aufnimmst, auch für ältere Notizen.
• Jährlich, mit 3 Tagen kostenlosem Test
• Monatlich
• Lebenslang, einmalige Zahlung
Die Preise siehst du in der App, sie unterscheiden sich je nach Land.
Abos verlängern sich automatisch, wenn du nicht mindestens 24 Stunden vor Ablauf des Zeitraums kündigst. Verwalten unter Einstellungen > Apple-ID > Abonnements.

Nutzungsbedingungen: https://murmur.netofficials.com/terms/
Datenschutzerklärung: https://murmur.netofficials.com/privacy/""",
    ),
    "French": dict(
        name="Murmur: Audio en Texte",
        subtitle="Transcription hors ligne",
        keywords="dictée,vocal,whisper,notes,réunion,cours,entretien,dictaphone,sous-titres,ia,srt,privée,mémo",
        whatsnew="""• Sélectionnez plusieurs notes pour les partager ou les supprimer
• Rétablir dans l'éditeur de transcription
• Les longs enregistrements continuent d'être transcrits quand vous quittez l'app (iOS 26)
• Des résumés sur tous les appareils : sans Apple Intelligence, téléchargez un petit modèle
• Choisissez votre langue dès le début, plus de 50 disponibles
• Ponctuation dictée facultative : dites « virgule » ou « nouveau paragraphe »
• Partagez n'importe quelle ligne sous forme d'image
• Transcrivez à nouveau dans une autre langue sur iPhone, iPad et Mac""",
        promo="Transcrivez réunions, cours et notes vocales sur votre appareil avec Whisper. Sans compte, sans envoi de données, même hors ligne. Essayez Pro 3 jours gratuitement.",
        description="""Transformez la voix en texte sans l'envoyer nulle part.

Murmur transcrit vos réunions, cours, entretiens et notes vocales. Enregistrez ou importez de l'audio et de la vidéo existants, et obtenez une transcription précise grâce à Whisper, qui fonctionne directement sur votre appareil. Pas de serveur, pas de compte. Votre audio et votre texte ne sont jamais envoyés chez nous, et Murmur fonctionne même en mode avion après le téléchargement unique du modèle vocal.

Transcrit en plus de 50 langues, dont le français et l'anglais. L'interface de l'app est pour l'instant en anglais.

ENREGISTRER OU IMPORTER
• Enregistrez d'une touche et repérez les moments importants
• Importez depuis Fichiers, ou des vidéos depuis Photos, et traitez-en plusieurs à la suite
• Envoyez des enregistrements depuis votre Apple Watch et retrouvez-les transcrits sur votre iPhone
• Dictez la ponctuation : dites « virgule », « point » ou « nouveau paragraphe » et le symbole apparaît (anglais uniquement, facultatif)

LIRE, CHERCHER, CORRIGER
• Touchez une ligne pour lire à partir de cet instant
• Cherchez dans toutes vos notes, puis cherchez et remplacez dans une transcription
• Modifiez le texte, scindez et fusionnez les lignes, indiquez qui parle, à la main ou automatiquement (facultatif, sur l'appareil)
• Ajoutez vos noms et termes à un dictionnaire personnel pour qu'ils soient écrits comme vous le voulez

DES RÉSUMÉS QUI RESTENT PRIVÉS
• Résumés de réunion, de cours ou en liste, avec les actions à mener
• Créés sur votre appareil : avec Apple Intelligence quand il est disponible, ou avec un petit modèle à télécharger sur les autres appareils

EXPORTEZ COMME VOUS VOULEZ
• Texte, Markdown, sous-titres (SRT) ou audio
• Partagez vers n'importe quelle app ou copiez dans le presse-papiers
• Transformez n'importe quelle ligne en image à publier

SUR TOUS VOS APPAREILS
• iPhone, iPad, Mac et Apple Watch
• La synchronisation iCloud, facultative, garde vos notes, transcriptions, dossiers et dictionnaire à jour via votre iCloud privé. Elle est désactivée par défaut. L'audio reste sur l'appareil qui l'a enregistré.
• Sur Mac : enregistreur dans la barre des menus et raccourci global pour enregistrer depuis n'importe quelle app

PRIVÉ PAR CONCEPTION
Aucune analyse. Aucune publicité. Aucun suivi. Murmur télécharge son modèle vocal une fois, puis fonctionne hors ligne.

MURMUR PRO
Gratuit : les 2 premières minutes de chaque note. Pro débloque les transcriptions complètes, la modification, l'export, chercher et remplacer, et les résumés pour tout ce que vous enregistrez, y compris vos anciennes notes.
• Annuel, avec 3 jours d'essai gratuit
• Mensuel
• À vie, paiement unique
Les prix s'affichent dans l'app et varient selon le pays.
Les abonnements se renouvellent automatiquement sauf résiliation au moins 24 heures avant la fin de la période. Gérez-les dans Réglages > identifiant Apple > Abonnements.

Conditions d'utilisation : https://murmur.netofficials.com/terms/
Politique de confidentialité : https://murmur.netofficials.com/privacy/""",
    ),
    "Portuguese (Brazil)": dict(
        name="Murmur: Áudio para Texto",
        subtitle="Transcrição offline e privada",
        keywords="transcrever,ditado,voz,whisper,notas,reunião,aula,entrevista,gravador,legendas,ia,srt,memo",
        whatsnew="""• Selecione várias notas para compartilhar ou apagar
• Refazer no editor de transcrição
• Gravações longas continuam sendo transcritas depois que você sai do app (iOS 26)
• Resumos em todos os aparelhos: sem a Apple Intelligence, baixe um modelo pequeno
• Escolha seu idioma ao começar, mais de 50 disponíveis
• Pontuação falada opcional: diga “vírgula” ou “novo parágrafo”
• Compartilhe qualquer linha como imagem
• Transcreva de novo em outro idioma no iPhone, iPad e Mac""",
        promo="Transcreva reuniões, aulas e notas de voz no seu aparelho com o Whisper. Sem conta, sem envio de dados, funciona offline. Teste o Pro por 3 dias grátis.",
        description="""Transforme voz em texto sem enviá-la para lugar nenhum.

O Murmur transcreve reuniões, aulas, entrevistas e notas de voz. Grave ou importe áudios e vídeos que você já tem e receba uma transcrição precisa do Whisper, que roda direto no seu aparelho. Sem servidores e sem contas. Seu áudio e seu texto nunca são enviados para nós, e o Murmur funciona até no modo avião depois de baixar o modelo de voz uma única vez.

Transcreve em mais de 50 idiomas, incluindo português e inglês. As telas do app estão em inglês por enquanto.

GRAVE OU IMPORTE
• Grave com um toque e marque os momentos importantes
• Importe de Arquivos, ou vídeos de Fotos, e transcreva vários em fila
• Envie gravações do Apple Watch e encontre tudo transcrito no iPhone
• Dite a pontuação: diga “vírgula”, “ponto” ou “novo parágrafo” e o símbolo aparece (só em inglês, opcional)

LEIA, BUSQUE E CORRIJA
• Toque em qualquer linha para ouvir a partir daquele ponto
• Busque em todas as notas e use localizar e substituir em uma transcrição
• Edite o texto, divida e junte linhas e indique quem falou, à mão ou automaticamente (opcional, no aparelho)
• Adicione seus nomes e termos a um dicionário pessoal para que sejam escritos do seu jeito

RESUMOS QUE FICAM PRIVADOS
• Resumos de reunião, aula ou em tópicos, com tarefas
• Criados no seu aparelho: com a Apple Intelligence onde houver, ou com um modelo pequeno que você baixa nos outros aparelhos

EXPORTE DO SEU JEITO
• Texto, Markdown, legendas (SRT) ou áudio
• Compartilhe com qualquer app ou copie para a área de transferência
• Transforme qualquer linha em uma imagem para postar

EM TODOS OS SEUS APARELHOS
• iPhone, iPad, Mac e Apple Watch
• A sincronização com o iCloud é opcional e mantém notas, transcrições, pastas e dicionário em dia no seu iCloud privado. Vem desativada. O áudio fica no aparelho que gravou.
• No Mac: gravador na barra de menus e um atalho global para gravar de qualquer app

PRIVADO POR PROJETO
Sem análises. Sem anúncios. Sem rastreamento. O Murmur baixa o modelo de voz uma vez e depois funciona offline.

MURMUR PRO
Grátis: os primeiros 2 minutos de cada nota. O Pro libera transcrições completas, edição, exportação, localizar e substituir e resumos de tudo o que você grava, inclusive notas antigas.
• Anual, com 3 dias de teste grátis
• Mensal
• Vitalício, pagamento único
Os preços aparecem no app e variam conforme o país.
As assinaturas são renovadas automaticamente, a menos que você cancele pelo menos 24 horas antes do fim do período. Gerencie em Ajustes > ID Apple > Assinaturas.

Termos de uso: https://murmur.netofficials.com/terms/
Política de privacidade: https://murmur.netofficials.com/privacy/""",
    ),
}

LIMITS = dict(name=30, subtitle=30, keywords=100, promo=170, description=4000, whatsnew=4000)


def words(text):
    return set(re.findall(r"[^\W\d_]+", text.lower()))


def check():
    ok = True
    for loc, d in LOCALES.items():
        print(loc)
        for field, limit in LIMITS.items():
            value = d[field]
            n = len(value)
            flag = "ok " if n <= limit else "BAD"
            ok &= n <= limit
            print(f"  {flag} {field}: {n}/{limit}")
        if " " in d["keywords"].replace(",", ""):
            pass
        spaces = ", " in d["keywords"]
        if spaces:
            print("  BAD keywords have a space after a comma")
            ok = False
        used = words(d["name"]) | words(d["subtitle"])
        dupes = [w for w in d["keywords"].split(",") if words(w) and words(w) <= used]
        if dupes:
            print("  note: keywords repeat name/subtitle words:", dupes)
    return ok


def write():
    out = ["# Localized store listings", "",
           "Generated from `store/localized_listings.py` (limits checked there). The app screens are English only,",
           "so each description says so. Have a native speaker review before launch.", ""]
    for loc, d in LOCALES.items():
        out += [f"## {loc}", "", f"- Name: `{d['name']}`", f"- Subtitle: `{d['subtitle']}`",
                f"- Keywords: `{d['keywords']}`", f"- Promotional text: `{d['promo']}`", "", "What's New (1.1):", "", "```", d["whatsnew"], "```", "", "```", d["description"], "```", ""]
    open("store/listing-localized.md", "w").write("\n".join(out))


if __name__ == "__main__":
    good = check()
    if "--write" in sys.argv:
        write()
    sys.exit(0 if good else 1)
