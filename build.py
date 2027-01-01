from pathlib import Path
root=Path(__file__).parent
config=(root/'config.js').read_text()
source=config+'\n;(function(){\n'+(root/'core.js').read_text()+'\n'+(root/'ui.js').read_text()+'\n})();\n'
(root/'app.js').write_text(source)
# Inline code + stylesheet: version consistency and startup independent of separate JS requests.
css=(root/'style.css').read_text()
motion=(root/'motion.html').read_text()
motion_js=(root/'music-motion.js').read_text()
for path,role,title,headline,description in [('index.html','client','Richiedi una canzone','Il palco è tuo.','Collegamento all’archivio karaoke in corso.'),('dj.html','dj','Regia DJ','Regia DJ','Connessione alla regia riservata in corso.'),('screen.html','screen','Proiettore','Cantiamo insieme!','Collegamento alla coda karaoke in corso.')]:
 fallback=f'<header class="top"><div class="brand"><div class="logo">♫</div><div><strong>Carlo.Mes</strong><small>KARAOKE STATION</small></div></div><span class="pill">AVVIO</span></header><section id="boot" class="panel stack" style="max-width:680px;margin:6vh auto"><h1>{headline}</h1><p id="boot-message">{description}</p><button onclick="location.reload()">Ricarica pagina</button></section>'
 html=f'<!doctype html>\n<html lang="it"><head><meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="theme-color" content="#071421"><title>{title} · Carlo.Mes Karaoke Station</title><style>{css}</style></head><body data-role="{role}">{motion}<main id="app" class="{role}" aria-live="polite">{fallback}</main><div id="toast" role="status"></div><noscript>Attiva JavaScript per utilizzare Karaoke Station.</noscript><script>window.addEventListener("error",function(e){{var b=document.getElementById("boot-message");if(b)b.textContent="Errore di avvio. Ricarica la pagina.";}});</script><script>{motion_js}</script><script>{source}</script></body></html>'
 (root/path).write_text(html)
