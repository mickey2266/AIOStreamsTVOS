import Foundation

/**
 * The notice that the Apple TV app is moving to wizaarddlabs/aiostreams-ios, the iPhone and iPad app's
 * repository, replacing the Apple TV app there and still maintained by both. It is built there under
 * that repository's bundle identifier (`io.github.aiostreams-ios.tv`), so it installs as a new app
 * rather than updating this one, and the notice says to add its AltStore JSON or bookmark the
 * repository. Shown once, on the first launch that loads the page (MainViewController's
 * `offerMigration`).
 *
 * Not in the app built in the new repository, which carries this app's code in `AIOStreamsTVOS/` and
 * is the one the notice points to. Told apart by its bundle identifier's start rather than by this
 * app's exact one, as AltStore, SideStore and others re-sign with a suffix of their own (a team ID).
 */
enum MigrationNotice {
    /// Where the app is moving to; its README has the Apple TV source (its AltStore JSON).
    static let page = URL(string: "https://github.com/wizaarddlabs/aiostreams-ios")!
    static let pageText = "github.com/wizaarddlabs/aiostreams-ios"
    /// The new repository's bundle identifiers (`io.github.aiostreams-ios.tv`), and any re-signed with a suffix.
    private static let movedToBundlePrefix = "io.github.aiostreams-ios"
    private static let shownKey = "migration.shown"

    /// Not yet shown, in any app but the one it points to.
    static var due: Bool {
        let id = Bundle.main.bundleIdentifier ?? ""
        return !id.hasPrefix(movedToBundlePrefix) && !UserDefaults.standard.bool(forKey: shownKey)
    }

    static func markShown() {
        UserDefaults.standard.set(true, forKey: shownKey)
    }
}

/**
 * The migration notice's words, in the page's language among those the web app has catalogs for
 * (`AppLanguage`), addressing the reader as each catalog does, as `UpdateNoticeText` does.
 */
struct MigrationNoticeText: Sendable {
    let title: String
    /// Where the app is moving to.
    let message: @Sendable (_ page: String) -> String
    let showPage: String
    let ok: String

    static func text(for language: String) -> MigrationNoticeText { AppLanguage.pick(texts, for: language) }

    private static let texts: [String: MigrationNoticeText] = [
        "en-GB": MigrationNoticeText(
            title: "This app is moving",
            message: { "This Apple TV app is moving to the same repo as Wizaardd's iPhone and iPad app, at \($0), and new versions will come from there, replacing Wizaardd's current Apple TV app. It will continue to be maintained by me as well as Wizaardd. It will install as a new app instead of an update to this one: add its AltStore JSON to the app you sideload with or bookmark the repo." },
            showPage: "Show the New Page",
            ok: "OK"
        ),
        "ar": MigrationNoticeText(
            title: "هذا التطبيق ينتقل",
            message: { "ينتقل تطبيق Apple TV هذا إلى المستودع نفسه الذي يضم تطبيق Wizaardd لـ iPhone وiPad، في \($0)، ومن هناك ستصدر الإصدارات الجديدة، لتحل محل تطبيق Wizaardd الحالي لـ Apple TV. وسأواصل صيانته أنا وWizaardd معًا. سيُثبَّت كتطبيق جديد لا كتحديث لهذا التطبيق: أضف ملف AltStore JSON الخاص به إلى التطبيق الذي تثبّت به التطبيقات جانبيًا، أو احفظ المستودع في المفضلة." },
            showPage: "عرض الصفحة الجديدة",
            ok: "حسنًا"
        ),
        "ca": MigrationNoticeText(
            title: "Aquesta aplicació es trasllada",
            message: { "Aquesta aplicació d'Apple TV es trasllada al mateix repositori que l'aplicació d'iPhone i iPad de Wizaardd, a \($0), i les versions noves sortiran d'allà, en substitució de l'aplicació d'Apple TV actual de Wizaardd. La continuarem mantenint jo i també Wizaardd. S'instal·larà com una aplicació nova, no com una actualització d'aquesta: afegeix-ne l'AltStore JSON a l'aplicació amb què instal·les, o desa el repositori a les adreces d'interès." },
            showPage: "Mostra la pàgina nova",
            ok: "D'acord"
        ),
        "de": MigrationNoticeText(
            title: "Diese App zieht um",
            message: { "Diese Apple-TV-App zieht in dasselbe Repo wie Wizaardds iPhone- und iPad-App um, unter \($0), und neue Versionen kommen dann von dort und ersetzen Wizaardds bisherige Apple-TV-App. Gepflegt wird sie weiterhin von mir und von Wizaardd. Sie wird als neue App installiert, nicht als Update dieser App: Füge ihre AltStore-JSON in der App hinzu, mit der du per Sideload installierst, oder setz dir ein Lesezeichen für das Repo." },
            showPage: "Neue Seite ansehen",
            ok: "OK"
        ),
        "el": MigrationNoticeText(
            title: "Αυτή η εφαρμογή μετακομίζει",
            message: { "Αυτή η εφαρμογή για Apple TV μετακομίζει στο ίδιο αποθετήριο με την εφαρμογή του Wizaardd για iPhone και iPad, στο \($0), και οι νέες εκδόσεις θα έρχονται από εκεί, αντικαθιστώντας την τωρινή εφαρμογή του Wizaardd για Apple TV. Θα συνεχίσω να τη συντηρώ εγώ μαζί με τον Wizaardd. Θα εγκατασταθεί ως νέα εφαρμογή και όχι ως ενημέρωση αυτής: πρόσθεσε το AltStore JSON της στην εφαρμογή με την οποία εγκαθιστάς ή αποθήκευσε το αποθετήριο στους σελιδοδείκτες." },
            showPage: "Προβολή της νέας σελίδας",
            ok: "OK"
        ),
        "es": MigrationNoticeText(
            title: "Esta app se muda",
            message: { "Esta app de Apple TV se muda al mismo repositorio que la app de iPhone y iPad de Wizaardd, en \($0), y las versiones nuevas saldrán de allí, sustituyendo a la app de Apple TV actual de Wizaardd. Seguiremos manteniéndola yo y también Wizaardd. Se instalará como una app nueva, no como una actualización de esta: añade su AltStore JSON a la app con la que instalas, o guarda el repositorio en favoritos." },
            showPage: "Ver la página nueva",
            ok: "Aceptar"
        ),
        "fi": MigrationNoticeText(
            title: "Tämä sovellus muuttaa",
            message: { "Tämä Apple TV -sovellus muuttaa samaan repoon kuin Wizaarddin iPhone- ja iPad-sovellus, osoitteeseen \($0), ja uudet versiot tulevat jatkossa sieltä ja korvaavat Wizaarddin nykyisen Apple TV -sovelluksen. Ylläpidän sitä edelleen itse yhdessä Wizaarddin kanssa. Se asentuu uutena sovelluksena eikä tämän päivityksenä: lisää sen AltStore JSON sovellukseen, jolla asennat, tai tallenna repo kirjanmerkkeihin." },
            showPage: "Näytä uusi sivu",
            ok: "OK"
        ),
        "fr": MigrationNoticeText(
            title: "Cette app déménage",
            message: { "Cette app Apple TV déménage dans le même dépôt que l'app iPhone et iPad de Wizaardd, sur \($0), et les nouvelles versions viendront de là, en remplacement de l'app Apple TV actuelle de Wizaardd. Je continuerai à la maintenir, avec Wizaardd. Elle s'installera comme une nouvelle app et non comme une mise à jour de celle-ci : ajoutez son JSON AltStore à l'app avec laquelle vous installez, ou ajoutez le dépôt à vos favoris." },
            showPage: "Voir la nouvelle page",
            ok: "OK"
        ),
        "he": MigrationNoticeText(
            title: "האפליקציה הזו עוברת",
            message: { "אפליקציית Apple TV הזו עוברת לאותו מאגר שבו נמצאת אפליקציית ה־iPhone וה־iPad של Wizaardd, ב־\($0), והגרסאות החדשות יצאו משם ויחליפו את אפליקציית ה־Apple TV הנוכחית של Wizaardd. אני אמשיך לתחזק אותה, יחד עם Wizaardd. היא תותקן כאפליקציה חדשה ולא כעדכון לאפליקציה הזו: אפשר להוסיף את ה־AltStore JSON שלה לאפליקציה שמשמשת להתקנה הצדדית, או לשמור את המאגר במועדפים." },
            showPage: "הצגת הדף החדש",
            ok: "אישור"
        ),
        "id": MigrationNoticeText(
            title: "Aplikasi ini akan pindah",
            message: { "Aplikasi Apple TV ini pindah ke repo yang sama dengan aplikasi iPhone dan iPad milik Wizaardd, di \($0), dan versi baru akan dirilis dari sana, menggantikan aplikasi Apple TV Wizaardd yang sekarang. Aplikasi ini akan tetap saya kelola bersama Wizaardd. Aplikasi tersebut akan terpasang sebagai aplikasi baru, bukan sebagai pembaruan aplikasi ini: tambahkan AltStore JSON-nya ke aplikasi yang Anda gunakan untuk memasang, atau tandai repo tersebut." },
            showPage: "Tampilkan Halaman Baru",
            ok: "OK"
        ),
        "it": MigrationNoticeText(
            title: "Questa app si trasferisce",
            message: { "Questa app per Apple TV si trasferisce nello stesso repository dell'app per iPhone e iPad di Wizaardd, su \($0), e le nuove versioni arriveranno da lì, al posto dell'attuale app per Apple TV di Wizaardd. Continuerò a mantenerla io, insieme a Wizaardd. Si installerà come una nuova app e non come un aggiornamento di questa: aggiungi il suo AltStore JSON all'app con cui installi, oppure salva il repository nei preferiti." },
            showPage: "Mostra la nuova pagina",
            ok: "OK"
        ),
        "ms": MigrationNoticeText(
            title: "Apl ini akan berpindah",
            message: { "Apl Apple TV ini berpindah ke repo yang sama dengan apl iPhone dan iPad Wizaardd, di \($0), dan versi baharu akan datang dari sana, menggantikan apl Apple TV Wizaardd yang sedia ada. Saya akan terus menyelenggarakannya bersama Wizaardd. Ia akan dipasang sebagai apl baharu, bukan sebagai kemas kini kepada apl ini: tambahkan AltStore JSON-nya pada apl yang anda gunakan untuk memasang, atau tanda buku repo itu." },
            showPage: "Tunjukkan Halaman Baharu",
            ok: "OK"
        ),
        "nb": MigrationNoticeText(
            title: "Denne appen flytter",
            message: { "Denne Apple TV-appen flytter til samme repo som Wizaardds iPhone- og iPad-app, på \($0), og nye versjoner kommer derfra og erstatter Wizaardds nåværende Apple TV-app. Den vedlikeholdes fortsatt av meg og av Wizaardd. Den installeres som en ny app, ikke som en oppdatering av denne: legg til AltStore-JSON-en dens i appen du installerer med, eller lagre repoet som bokmerke." },
            showPage: "Vis den nye siden",
            ok: "OK"
        ),
        "nl": MigrationNoticeText(
            title: "Deze app verhuist",
            message: { "Deze Apple TV-app verhuist naar dezelfde repo als de iPhone- en iPad-app van Wizaardd, op \($0), en nieuwe versies komen voortaan daarvandaan, ter vervanging van de huidige Apple TV-app van Wizaardd. Ik blijf hem onderhouden, samen met Wizaardd. Hij wordt geïnstalleerd als een nieuwe app, niet als update van deze: voeg zijn AltStore-JSON toe aan de app waarmee je installeert, of sla de repo op als bladwijzer." },
            showPage: "De nieuwe pagina bekijken",
            ok: "OK"
        ),
        "pl": MigrationNoticeText(
            title: "Ta aplikacja się przenosi",
            message: { "Ta aplikacja na Apple TV przenosi się do tego samego repozytorium co aplikacja Wizaardda na iPhone'a i iPada, pod adres \($0), i stamtąd będą pochodzić nowe wersje, które zastąpią obecną aplikację Wizaardda na Apple TV. Nadal będę ją rozwijać razem z Wizaarddem. Zainstaluje się jako nowa aplikacja, a nie jako aktualizacja tej: dodaj jej AltStore JSON w aplikacji, którą instalujesz, albo dodaj repozytorium do zakładek." },
            showPage: "Pokaż nową stronę",
            ok: "OK"
        ),
        "pt": MigrationNoticeText(
            title: "Esta app está de mudança",
            message: { "Esta app para Apple TV vai mudar-se para o mesmo repositório da app para iPhone e iPad do Wizaardd, em \($0), e as novas versões vão sair de lá, substituindo a atual app para Apple TV do Wizaardd. Vou continuar a mantê-la, juntamente com o Wizaardd. Vai instalar-se como uma app nova e não como uma atualização desta: adicione o AltStore JSON dela à app com que instala, ou guarde o repositório nos marcadores." },
            showPage: "Ver a nova página",
            ok: "OK"
        ),
        "pt-BR": MigrationNoticeText(
            title: "Este app está de mudança",
            message: { "Este app para Apple TV vai se mudar para o mesmo repositório do app para iPhone e iPad do Wizaardd, em \($0), e as novas versões vão sair de lá, substituindo o app para Apple TV atual do Wizaardd. Vou continuar mantendo ele, junto com o Wizaardd. Ele será instalado como um app novo, e não como uma atualização deste: adicione o AltStore JSON dele no app que você usa para instalar, ou salve o repositório nos favoritos." },
            showPage: "Ver a nova página",
            ok: "OK"
        ),
        "ro": MigrationNoticeText(
            title: "Această aplicație se mută",
            message: { "Această aplicație pentru Apple TV se mută în același repo cu aplicația lui Wizaardd pentru iPhone și iPad, la \($0), iar versiunile noi vor veni de acolo, înlocuind actuala aplicație pentru Apple TV a lui Wizaardd. Voi continua să o întrețin, împreună cu Wizaardd. Se va instala ca o aplicație nouă, nu ca o actualizare a acesteia: adaugă-i fișierul AltStore JSON în aplicația cu care instalezi sau salvează repo-ul în marcaje." },
            showPage: "Vezi pagina nouă",
            ok: "OK"
        ),
        "ru": MigrationNoticeText(
            title: "Приложение переезжает",
            message: { "Это приложение для Apple TV переезжает в тот же репозиторий, что и приложение Wizaardd для iPhone и iPad, на \($0), и новые версии будут выходить там, заменив нынешнее приложение Wizaardd для Apple TV. Поддерживать его по-прежнему буду я, вместе с Wizaardd. Оно установится как новое приложение, а не как обновление этого: добавьте его AltStore JSON в приложение, через которое устанавливаете, или добавьте репозиторий в закладки." },
            showPage: "Открыть новую страницу",
            ok: "OK"
        ),
        "sl": MigrationNoticeText(
            title: "Ta aplikacija se seli",
            message: { "Ta aplikacija za Apple TV se seli v isti repozitorij kot Wizaarddova aplikacija za iPhone in iPad, na \($0), in nove različice bodo prihajale od tam ter nadomestile Wizaarddovo sedanjo aplikacijo za Apple TV. Še naprej jo bova vzdrževala jaz in Wizaardd. Namestila se bo kot nova aplikacija, ne kot posodobitev te: dodajte njen AltStore JSON v aplikacijo, s katero nameščate, ali repozitorij shranite med zaznamke." },
            showPage: "Prikaži novo stran",
            ok: "V redu"
        ),
        "sv": MigrationNoticeText(
            title: "Den här appen flyttar",
            message: { "Den här Apple TV-appen flyttar till samma repo som Wizaardds iPhone- och iPad-app, på \($0), och nya versioner kommer därifrån och ersätter Wizaardds nuvarande Apple TV-app. Den underhålls fortsatt av mig och av Wizaardd. Den installeras som en ny app, inte som en uppdatering av den här: lägg till dess AltStore-JSON i appen du installerar med, eller bokmärk repot." },
            showPage: "Visa den nya sidan",
            ok: "OK"
        ),
        "tr": MigrationNoticeText(
            title: "Bu uygulama taşınıyor",
            message: { "Bu Apple TV uygulaması, Wizaardd'ın iPhone ve iPad uygulamasıyla aynı depoya, \($0) adresine taşınıyor; yeni sürümler oradan çıkacak ve Wizaardd'ın şu anki Apple TV uygulamasının yerini alacak. Uygulamanın bakımını Wizaardd ile birlikte ben de yapmaya devam edeceğim. Bu uygulamanın güncellemesi olarak değil, yeni bir uygulama olarak yüklenecek: AltStore JSON'unu yüklemek için kullandığınız uygulamaya ekleyin veya depoyu yer işaretlerine ekleyin." },
            showPage: "Yeni Sayfayı Görüntüle",
            ok: "Tamam"
        ),
        "vi": MigrationNoticeText(
            title: "Ứng dụng này sắp chuyển nhà",
            message: { "Ứng dụng Apple TV này sẽ chuyển sang cùng kho với ứng dụng iPhone và iPad của Wizaardd, tại \($0), và các phiên bản mới sẽ ra từ đó, thay cho ứng dụng Apple TV hiện tại của Wizaardd. Tôi sẽ tiếp tục duy trì ứng dụng cùng với Wizaardd. Ứng dụng sẽ được cài như một ứng dụng mới chứ không phải bản cập nhật của ứng dụng này: hãy thêm AltStore JSON của nó vào ứng dụng bạn dùng để cài, hoặc lưu dấu trang kho đó." },
            showPage: "Xem trang mới",
            ok: "OK"
        ),
        "zh-Hans": MigrationNoticeText(
            title: "此应用即将迁移",
            message: { "此 Apple TV 应用将迁移到与 Wizaardd 的 iPhone 和 iPad 应用相同的仓库，位于 \($0)，新版本将从那里发布，并取代 Wizaardd 现有的 Apple TV 应用。我会继续与 Wizaardd 一起维护它。它将作为新应用安装，而不是作为本应用的更新：请将它的 AltStore JSON 添加到你用来安装的应用中，或将该仓库加入书签。" },
            showPage: "显示新页面",
            ok: "好"
        ),
    ]
}
