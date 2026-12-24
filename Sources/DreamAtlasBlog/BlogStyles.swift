let blogCSS = """
:root {
  color-scheme: light dark;
  --sky: #edeafb;
  --paper: #fffcf4;
  --wash: #f7dccc;
  --ink: #27213c;
  --muted: #605370;
  --line: #cbbfd8;
  --accent: #593887;
}
@media (prefers-color-scheme: dark) {
  :root {
    --sky: #211b36;
    --paper: #191624;
    --wash: #40294a;
    --ink: #f8eef9;
    --muted: #cbbbda;
    --line: #574763;
    --accent: #e2c4ff;
  }
}
*, *::before, *::after { box-sizing: border-box; }
body {
  margin: 0;
  min-height: 100vh;
  background: radial-gradient(ellipse at 86% 0%, var(--wash), transparent 34rem),
              linear-gradient(var(--sky), var(--paper) 43rem);
  color: var(--ink);
  font: 1.1rem/1.65 Georgia, serif;
  overflow-wrap: anywhere;
}
.shell { width: min(100% - 2.5rem, 67rem); margin: 0 auto; padding: 2rem 0 4rem; }
.masthead {
  display: flex;
  align-items: center;
  gap: clamp(.85rem, 3vw, 2rem);
  padding: clamp(2.5rem, 9vw, 8rem) 0 clamp(2rem, 6vw, 4rem);
  border-bottom: 1px solid var(--line);
}
.masthead-logo {
  flex: none;
  width: clamp(3.55rem, 9vw, 6.625rem);
  height: auto;
  border-radius: 20%;
}
.masthead h1, .masthead-title { min-width: 0; }
.masthead-compact { padding: 0 0 .9rem; margin-bottom: 1rem; gap: .85rem; }
.masthead-compact .masthead-logo { width: clamp(2.4rem, 6vw, 3.2rem); }
.masthead-title { margin: 0; font-size: clamp(1.2rem, 3vw, 1.65rem); line-height: 1.15; }
.site-link {
  display: grid;
  place-items: center;
  flex: none;
  width: 2.75rem;
  height: 2.75rem;
  margin-inline-start: auto;
  border: 1px solid var(--line);
  border-radius: .65rem;
  background: var(--paper);
}
.site-link:hover { border-color: currentColor; }
.site-link svg {
  width: 1.35rem;
  height: 1.35rem;
  fill: none;
  stroke: currentColor;
  stroke-width: 1.7;
  stroke-linecap: round;
  stroke-linejoin: round;
}
h1, h2 { margin: 0; line-height: 1.08; font-weight: normal; }
h1 { font-size: clamp(2.65rem, 8vw, 6rem); letter-spacing: -.05em; }
a { color: var(--accent); text-underline-offset: .18em; }
a:hover { text-decoration-thickness: .14em; }
a:focus-visible { outline: 2px solid currentColor; outline-offset: .2em; }
time, .back { font: 500 .85rem/1.5 system-ui, sans-serif; }
time { display: block; color: var(--muted); margin-bottom: .7rem; }
.post-list {
  list-style: none;
  padding: 0;
  margin: 1.5rem 0 0;
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(min(100%, 17rem), 1fr));
  grid-auto-rows: 1fr;
  gap: 1rem;
}
.post-count { margin: 1.5rem 0 0; color: var(--muted); font: 500 .9rem/1.5 system-ui, sans-serif; }
.card { background: var(--paper); border: 1px solid var(--line); border-radius: 1.1rem; overflow: hidden; min-width: 0; }
.card:focus-within { outline: 2px solid var(--accent); outline-offset: .2em; }
.card-text { padding: 1.4rem; }
.card h2 { font-size: clamp(1.6rem, 3.2vw, 2.05rem); }
.card p { font-size: 1rem; margin: .8rem 0 0; }
.card-media {
  position: relative;
  aspect-ratio: 16/9;
  background: radial-gradient(ellipse at 68% 28%, var(--wash), transparent 70%),
              linear-gradient(135deg, var(--sky), var(--paper));
}
.cover { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; }
.featured {
  display: grid;
  grid-template-columns: minmax(0, 1fr) minmax(0, 1fr);
  min-height: clamp(15rem, 26vw, 22rem);
  margin-top: 1.5rem;
}
.featured .card-media { aspect-ratio: auto; }
.featured .card-text { align-self: center; padding: clamp(1.4rem, 4vw, 3rem); }
.featured h2 { font-size: clamp(2.2rem, 4vw, 3.5rem); }
.article-shell { width: min(100% - 2.5rem, 46rem); }
.article-header { padding: 2.5rem 0 1.6rem; border-bottom: 1px solid var(--line); margin-bottom: 1.6rem; }
.article-header h1 { font-size: clamp(2.5rem, 7vw, 4.7rem); }
.story { display: flow-root; }
.story p, .notes li { white-space: pre-wrap; }
.story p { margin: 0 0 .45rem; }
.story blockquote {
  margin: .75rem 0;
  border-inline-start: .2rem solid var(--line);
  padding-inline-start: clamp(.85rem, 4vw, 1.5rem);
  font-style: italic;
}
.align-left { text-align: left; }
.align-center { text-align: center; }
.align-right { text-align: right; }
.align-justify { text-align: justify; }
.blank { height: .9rem; }
figure { clear: both; margin: 1.55rem 0; }
.figure-left, .figure-right { width: min(38%, 15rem); margin: .25rem 0 .75rem; }
.figure-left { float: left; margin-right: 1rem; }
.figure-right { float: right; margin-left: 1rem; }
figure img { display: block; max-width: 100%; height: auto; margin: 0 auto; border-radius: .65rem; }
figcaption { margin-top: .5rem; text-align: center; color: var(--muted); font: .9rem/1.5 system-ui, sans-serif; }
.notes { clear: both; margin-top: 2.4rem; padding-top: 1rem; border-top: 1px solid var(--line); }
.notes ol { padding-inline-start: 1.5rem; font-size: .95rem; }
.notes li + li { margin-top: .55rem; }
:target { outline: 2px solid var(--accent); outline-offset: .2em; }
@media (max-width: 43rem) {
  .featured { grid-template-columns: 1fr; min-height: 0; }
  .featured .card-media { aspect-ratio: 4/3; }
}
@media (max-width: 34rem) {
  .masthead h1 { font-size: clamp(2rem, 8vw, 2.65rem); }
  .figure-left, .figure-right { float: none; width: auto; margin: 1.15rem 0; }
  .shell { padding-top: 1.3rem; padding-bottom: 2.5rem; }
  .card-text { padding: 1.1rem; }
}
"""
