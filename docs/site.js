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
    journalAlt: "Editor di Dream Atlas con un sogno illustrato, comandi di formattazione e tag",
    journalCaption: "Un diario di esempio con sogni inventati.",
    features: "Funzionalità",
    write: "Tieni un diario dei sogni",
    writeDetails: "Scrivi con testo formattato, immagini e note. Cerca per titolo, testo o hashtag. Conserva la data originale di un vecchio sogno ed esporta una copia in PDF.",
    ai: "Correggi con l’AI locale",
    aiDetails: "Chiedi a Ollama, LM Studio, Unsloth Studio, Colibrì o Strata una correzione o spunti di riflessione. Rivedi ogni modifica proposta prima di applicarla.",
    mapAlt: "Mappa del diario con sogni collegati da un hashtag condiviso",
    map: "Ritrova i temi ricorrenti",
    mapDetails: "Aggiungi hashtag mentre scrivi. La mappa 3D mostra i sogni che condividono un tag e ti permette di aprire ogni racconto collegato.",
    blogAlt: "Anteprima del blog con un sogno inventato e l’illustrazione di un faro",
    blog: "Condividi una selezione",
    blogDetails: "Controlla l’anteprima del blog con i sogni che hai scelto e le loro immagini. Esportalo come sito statico o pubblicalo su GitHub Pages.",
    privacy: "Il diario resta sul tuo Mac.",
    privacyDetails: "L’AI è facoltativa e usa modelli sul Mac. Quando pubblichi un blog, GitHub riceve solo l’edizione che hai visto in anteprima e confermato.",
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
