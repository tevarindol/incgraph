#let fonts = ("Times New Roman", "Liberation Serif", "DejaVu Serif")
#let mono = ("Courier New", "Liberation Mono", "DejaVu Sans Mono")

#set text(font: fonts, size: 14pt, lang: "uk", hyphenate: false)
#set page(paper: "a4", margin: (left: 3cm, right: 1.5cm, top: 2cm, bottom: 2cm))
#set par(justify: true, leading: 1em, first-line-indent: 1.25cm, spacing: 1em)
#set heading(numbering: "1.1.")
#show heading.where(level: 1): it => align(center, it)
#show figure.caption: set text(size: 12pt)
#set figure.caption(separator: [ – ])

#{
  set par(justify: false, first-line-indent: 0pt, leading: 0.9em)
  align(center)[
    МІНІСТЕРСТВО ОСВІТИ І НАУКИ УКРАЇНИ \
    Національний технічний університет України \
    «Київський політехнічний інститут імені Ігоря Сікорського» \
    Факультет інформатики та обчислювальної техніки \
    Кафедра обчислювальної техніки
  ]
  v(1fr)
  align(center)[
    #text(size: 16pt, weight: "bold")[Розрахунково-графічна робота] \
    #v(1em)
    з дисципліни «Об’єктно-орієнтоване програмування» \
    #v(1em)
    на тему \
    «Автоматична побудова `#include`-ієрархій файлів проєктів C++» \
    #v(0.8em)
    Варіант №6
  ]
  v(1fr)
  grid(
    columns: (1fr, 1fr),
    align: (left, right),
    [
      Виконав: \
      студент групи ІМ-55 \
      Стеблевець Олександр Олександрович \
      Номер у списку – 26
    ],
    [Перевірив: \ Порєв В.М.],
  )
  v(2.5em)
  align(center)[Київ 2026]
}

#pagebreak()
#set page(numbering: "1", number-align: center)
#outline(title: [Зміст], depth: 1)

#pagebreak()
= Мета та завдання роботи

Мета роботи — розробити настільний застосунок для автоматичної побудови графа залежностей між файлами проєкту C++ та розділити аналіз файлів і відображення графа на окремі модулі.

За варіантом №6 програма має аналізувати файли `.cpp`, `.h` і `.rc`, розташовані в одній папці. Папку можна вибрати безпосередньо або вказати головний файл. Граф має відображати ієрархію залежностей між файлами. Якщо схема більша за вікно, користувач повинен мати змогу прокручувати її по горизонталі й вертикалі, зокрема після зміни розмірів вікна.

= Обґрунтування проєктного рішення

Для пошуку директив розглянуто регулярні вирази, власний лексичний аналізатор і препроцесор C++. Лексичний аналізатор дає змогу точніше розпізнавати конструкції мови, але для нього потрібно окремо реалізувати правила розбору. Препроцесор враховує параметри збирання та умовну компіляцію. Для пошуку явно записаних директив у файлах однієї папки достатньо регулярних виразів: ними можна замаскувати коментарі й сирі рядки, а потім знайти `#include`.

Інтерфейс реалізовано на Dart і Flutter для Linux. Замість указаного в завданні `GetOpenFileName` застосунок відкриває системні діалоги Linux через пакет `file_selector`. Для розміщення вершин використано алгоритм Суґіями з бібліотеки `graphview`.

#pagebreak()
= Пояснювальна записка

== Модель залежностей

Файли утворюють орієнтований граф. У моделі ребро `IncludeEdge` з’єднує файл, у якому записано директиву, з підключеним файлом. Кілька файлів можуть підключати один заголовок, тому він має одну спільну вершину. Якщо заголовок не знайдено серед файлів вибраної папки, його позначено як зовнішній.

На схемі стрілка йде від підключеного файлу до файлу, в якому записано директиву. Файли без зв’язків залишаються видимими.

== Реалізація

Модуль Analysis (`IncludeAnalysis`) читає файли вибраної папки, розпізнає директиви `#include` і формує `IncludeGraph`. Підпапки та системні шляхи заголовків не скануються; макроси в директивах і умови компіляції не обчислюються.

Модуль Viewer (`IncludeGraphView`) отримує готовий граф і передає його бібліотеці розміщення. Картка вершини показує назву файлу й короткий фрагмент його вмісту. Дві смуги прокручування дають змогу переглядати частини схеми за межами вікна.

`ProjectScreen` відкриває системні діалоги та передає шлях до папки аналізатору. Якщо користувач обирає головний файл, застосунок аналізує його батьківську папку. Помилка читання відображається окремим повідомленням.

== Висновки

Розроблено застосунок `incgraph` для побудови графа файлових залежностей проєктів C++. Аналіз файлів відокремлено від графічного інтерфейсу. Застосунок підтримує відкриття проєкту двома способами, позначає зовнішні заголовки й дає змогу переглядати граф, більший за розміри вікна. Роботу програми проілюстровано на прикладі TinyXML2.

#pagebreak()
= Вихідні тексти програми

#let listing(path, lang, new-page: true) = {
  if new-page { pagebreak(weak: true) }
  show raw.where(block: true): set text(font: mono, size: 9pt)
  show raw.where(block: true): set par(justify: false, first-line-indent: 0pt, leading: 0.55em)
  show figure: set block(breakable: true)
  set figure.caption(position: top)
  figure(
    raw(lang: lang, block: true, read("../" + path)),
    kind: "listing",
    supplement: [Лістинг],
    caption: raw(path),
  )
}

#listing("lib/main.dart", "dart", new-page: false)
#listing("lib/src/components/include_graph.dart", "dart", new-page: false)
#listing("lib/src/project_screen.dart", "dart")
#listing("lib/src/components/include_analysis.dart", "dart")
#listing("lib/src/components/include_graph_view.dart", "dart")
#listing("lib/src/components/include_file_card.dart", "dart", new-page: false)
#listing("lib/src/components/project_error_banner.dart", "dart")
#listing("linux/runner/main.cc", "cpp", new-page: false)
#listing("linux/runner/my_application.h", "cpp", new-page: false)
#listing("linux/runner/my_application.cc", "cpp")
#listing("linux/flutter/generated_plugin_registrant.h", "cpp")
#listing("linux/flutter/generated_plugin_registrant.cc", "cpp", new-page: false)

#pagebreak()
= Діаграма `#include`-ієрархії модулів

#figure(
  image("diagrams/includes.svg", width: 100%),
  supplement: [Рисунок],
  caption: [Залежності між C++-файлами Linux-оболонки та її заголовками],
)

Стрілка на схемі йде від заголовка до файлу, який його підключає. Пунктиром показано умовне підключення `gdk/gdkx.h` для X11. Модулі аналізу та відображення написано на Dart; між ними використовуються директиви `import`.

#pagebreak()
= Діаграма класів

#figure(
  image("diagrams/classes.svg", width: 100%),
  supplement: [Рисунок],
  caption: [Основні класи застосунку incgraph],
)

`IncludeAnalysis` створює модель `IncludeGraph`, яку використовує `IncludeGraphView`. Клас `IncludeFile` описує вершину, а `IncludeEdge` є типом запису з двома посиланнями на вершини. Картку кожної вершини будує `IncludeFileCard`.

#pagebreak()
= Ілюстрація роботи програми

#figure(
  image("illustrations/screenshot.png", width: 100%),
  supplement: [Рисунок],
  caption: [Фрагмент графа залежностей проєкту TinyXML2],
)

На рисунку видно, що `tinyxml2.cpp` підключає `tinyxml2.h`. Заголовки `stdio.h` і `stdlib.h` позначено як зовнішні, оскільки їх немає у вибраній папці. Горизонтальна смуга внизу вікна дає змогу переглянути решту графа.
