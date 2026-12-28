"use strict";

const copy = {
  it: {
    title: "Dream Atlas · Un diario dei sogni per Mac",
    description: "Dream Atlas è un diario dei sogni privato per Mac. Scrivi, collega e condividi i sogni che scegli.",
    skip: "Vai al contenuto",
    language: "Lingua",
    autoLanguage: "Lingua del browser",
    appearance: "Aspetto",
    autoTheme: "Aspetto del sistema",
    light: "Tema chiaro",
    dark: "Tema scuro",
    home: "Homepage di Glauco Silvestri",
    headline: "Un posto per i tuoi sogni.",
    intro: "Dream Atlas è un diario dei sogni privato per Mac. Scrivi quello che ricordi, ritrova i temi ricorrenti e condividi i racconti che scegli.",
    download: "Scarica per Mac",
    repository: "Repository GitHub",
    requirements: "macOS 14 o successivo · DMG e ZIP",
    journalAlt: "Editor di Dream Atlas con un sogno illustrato, comandi di formattazione e tab Diario e Interpretazioni",
    journalCaption: "L’editor di Dream Atlas con un sogno illustrato.",
    news: "Novità",
    newsTitle: "Aggiungi tag ai racconti senza tag",
    newsGenerate: "Dream Atlas 0.24.0 può aggiungere tag quando salvi un racconto che ne è privo. All’avvio puoi scegliere di elaborare quelli già salvati, anche da un diario ripristinato.",
    newsReview: "Attiva Tag automatici in Impostazioni e scegli un modello sul Mac o un provider remoto. Per usare il modello remoto occorre autorizzare l’invio di dati.",
    features: "Funzionalità",
    write: "Tieni un diario dei sogni",
    writeDetails: "Scrivi con testo formattato, immagini e note. Cerca per titolo, testo o hashtag. Conserva la data originale di un vecchio sogno ed esporta una copia in PDF.",
    ai: "Correggi e trova spunti con l’AI",
    aiDetails: "Chiedi a un modello sul Mac correzioni, spunti o interpretazioni. Puoi anche attivare OpenAI, Grok, Gemini o Claude con una chiave API personale.",
    overviewAlt: "Barra laterale di Dream Atlas con sogni di esempio datati e tab Diario e Interpretazioni",
    overview: "Ritrova sogni e interpretazioni",
    overviewDetails: "Passa dal diario alle interpretazioni salvate nella barra laterale oppure cerca per titolo o tag.",
    mapAlt: "Grafo 3D con nodi dei tag condivisi, controlli di rotazione e zoom e lista dei sogni collegati",
    map: "Ritrova i temi ricorrenti",
    mapDetails: "La mappa 3D mostra tutti i sogni attivi e li collega tramite i tag condivisi. Seleziona un sogno per esplorarne i collegamenti e aprire il racconto.",
    blogAlt: "Anteprima del blog con selezione per anno e un racconto illustrato di esempio",
    blog: "Condividi una selezione",
    blogDetails: "Seleziona i sogni uno per uno o per anno e rivedi il blog con le loro immagini. Esportalo come sito statico o pubblicalo su GitHub Pages.",
    privacy: "Il diario resta sul tuo Mac.",
    privacyDetails: "Puoi usare l’AI sul Mac. Se attivi l’AI remota, rivedi e approvi il testo prima di ogni invio. Quando pubblichi un blog, GitHub riceve l’edizione che hai visto in anteprima e confermato.",
    manual: "Leggi il manuale"
  }
};

const root = document.documentElement;
const languageButtons = [...document.querySelectorAll("[data-language]")];
const themeButtons = [...document.querySelectorAll("[data-theme-option]")];
const manual = document.querySelector("#manual");
const manualInEnglish = manual.href;
const titleInEnglish = document.title;
const description = document.querySelector('meta[name="description"]');
const descriptionInEnglish = description.content;
const translatedFields = [
  ...[...document.querySelectorAll("[data-text]")].map(node => ({
    key: node.dataset.text, set: value => { node.textContent = value; }, original: node.textContent
  })),
  ...[...document.querySelectorAll("[data-label], [data-alt]")].map(node => {
    const attribute = node.hasAttribute("data-label") ? "aria-label" : "alt";
    return {
      key: node.dataset.label ?? node.dataset.alt,
      set: value => node.setAttribute(attribute, value),
      original: node.getAttribute(attribute)
    };
  })
];

function readChoice(key, choices) {
  try {
    const value = localStorage.getItem(key);
    return choices.includes(value) ? value : "system";
  } catch {
    return "system";
  }
}

function saveChoice(key, value) {
  try {
    if (value === "system") localStorage.removeItem(key);
    else localStorage.setItem(key, value);
  } catch {
    // The controls also work when browser storage is disabled.
  }
}

const languageKey = "dream-atlas-language";
const themeKey = "dream-atlas-theme";
let language = readChoice(languageKey, ["it", "en"]);
let theme = readChoice(themeKey, ["light", "dark"]);

function applyLanguage() {
  const preferred = navigator.languages?.[0] ?? navigator.language;
  const italian = language === "it" || (language === "system" && /^it(?:-|$)/i.test(preferred));
  const strings = italian ? copy.it : null;
  root.lang = italian ? "it" : "en";
  for (const field of translatedFields) field.set(strings?.[field.key] ?? field.original);
  document.title = strings?.title ?? titleInEnglish;
  description.content = strings?.description ?? descriptionInEnglish;
  manual.href = italian ? manualInEnglish.replace(/INSTRUCTIONS\.md$/, "ISTRUZIONI.md") : manualInEnglish;
  for (const button of languageButtons) {
    button.setAttribute("aria-pressed", String(button.dataset.language === language));
  }
}

function applyTheme() {
  if (theme === "system") delete root.dataset.theme;
  else root.dataset.theme = theme;
  for (const button of themeButtons) {
    button.setAttribute("aria-pressed", String(button.dataset.themeOption === theme));
  }
}

for (const button of languageButtons) {
  button.addEventListener("click", () => {
    language = button.dataset.language;
    saveChoice(languageKey, language);
    applyLanguage();
  });
}

for (const button of themeButtons) {
  button.addEventListener("click", () => {
    theme = button.dataset.themeOption;
    saveChoice(themeKey, theme);
    applyTheme();
  });
}

window.addEventListener("languagechange", applyLanguage);
applyLanguage();
applyTheme();

const siteHeader = document.querySelector(".site-header");
function updateHeaderHeight() {
  root.style.setProperty("--header-height", `${siteHeader.offsetHeight}px`);
}

updateHeaderHeight();
new ResizeObserver(updateHeaderHeight).observe(siteHeader);
