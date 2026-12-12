-- StuperTranslate: Mexican (and general Latin American) chat slang.
-- Loaded after Data.lua and Engine.lua, so these meanings win over the textbook ones.
-- Format: words["word"] = { "english", kind } (kind: n noun, a adjective, f anything else)
--         phrases["a few words"] = "english"
--         whole["wholemessage"] = "english" (the whole message, no spaces or punctuation)
local _, ns = ...
local W, P = ns.W, ns.P
ns.WHOLE_EXTRA = ns.WHOLE_EXTRA or {}
local whole = ns.WHOLE_EXTRA

local Norm = ns.Norm or string.lower
local function words(list) for k, v in pairs(list) do W[Norm(k)] = v end end
local function phrases(list) for k, v in pairs(list) do P[Norm(k)] = v end end

words({
	-- people
	carnal = { "bro", "n" }, carnala = { "sis", "n" }, cuate = { "buddy", "n" }, cuata = { "buddy", "n" }, compadre = { "buddy", "n" },
	compita = { "buddy", "n" }, valedor = { "pal", "n" }, bato = { "dude", "n" }, vato = { "dude", "n" }, morro = { "kid", "n" },
	morra = { "girl", "n" }, chavo = { "kid", "n" }, chava = { "girl", "n" }, chamaco = { "kid", "n" }, escuincle = { "kid", "n" },
	plebe = { "kids", "n" }, raza = { "folks", "n" }, banda = { "crew", "n" }, chamacos = { "kids", "n" }, jefita = { "mom", "n" },
	jefito = { "dad", "n" }, jefe = { "boss", "n" }, jefa = { "boss", "n" }, ruca = { "girlfriend", "n" },
	viejo = { "old man", "n" }, morrito = { "little kid", "n" }, gringo = { "American", "n" }, ["güero"] = { "blondie", "n" },
	guero = { "blondie", "n" }, naco = { "tacky", "a" }, fresa = { "preppy", "a" }, mamon = { "stuck-up", "a" },
	-- money, stuff, work
	lana = { "money", "n" }, varo = { "peso", "n" }, varos = { "bucks", "n" }, baro = { "peso", "n" }, baros = { "bucks", "n" },
	feria = { "money", "n" }, billete = { "money", "n" }, chamba = { "job", "n" }, chambear = { "to work", "f" },
	chambeando = { "working", "f" }, bronca = { "problem", "n" }, broncas = { "problems", "n" }, rollo = { "thing", "n" },
	pedo = { "problem", "n" }, onda = { "vibe", "n" }, desmadre = { "mess", "n" }, cotorreo = { "hanging out", "n" },
	peda = { "party", "n" }, pisto = { "booze", "n" }, chupe = { "booze", "n" }, cruda = { "hangover", "n" }, crudo = { "hungover", "a" },
	torta = { "sandwich", "n" }, garnacha = { "street food", "n" }, chesco = { "soda", "n" }, chescos = { "sodas", "n" },
	troca = { "truck", "n" }, depa = { "apartment", "n" }, ["cantón"] = { "home", "n" }, canton = { "home", "n" },
	chela = { "beer", "n" }, chelas = { "beers", "n" }, cheve = { "beer", "n" }, cheves = { "beers", "n" }, caguama = { "big beer", "n" },
	-- describing things
	chido = { "cool", "a" }, chida = { "cool", "a" }, ["padrísimo"] = { "awesome", "a" }, padrisimo = { "awesome", "a" },
	["chingón"] = { "awesome", "a" }, chingon = { "awesome", "a" }, chingona = { "awesome", "a" }, ["perrón"] = { "awesome", "a" },
	perron = { "awesome", "a" }, poca = { "amazing", "a" }, chafa = { "lame", "a" }, gacho = { "harsh", "a" }, gacha = { "harsh", "a" },
	["cañón"] = { "tough", "a" }, canon = { "tough", "a" }, codo = { "stingy", "a" }, buena = { "good", "a" },
	cuchi = { "cute", "a" }, mamado = { "buff", "a" }, chiquito = { "tiny", "a" }, chiquita = { "tiny", "a" },
	-- interjections and fillers
	chale = { "ugh", "f" }, nel = { "nope", "f" }, nelson = { "nope", "f" }, ["simón"] = { "yeah", "f" }, simon = { "yeah", "f" },
	sale = { "ok", "f" }, sobres = { "sure", "f" }, ["órale"] = { "alright", "f" }, orale = { "alright", "f" },
	["ándale"] = { "come on", "f" }, andale = { "come on", "f" }, ["híjole"] = { "oh man", "f" }, hijole = { "oh man", "f" },
	aguas = { "watch out", "f" }, ahorita = { "in a bit", "f" }, ahoritita = { "right now", "f" }, ["nomás"] = { "just", "f" },
	nomas = { "just", "f" }, neta = { "seriously", "f" }, pues = { "well", "f" }, osea = { "like", "f" },
	mande = { "what?", "f" }, chin = { "dang", "f" }, chanfle = { "dang", "f" }, uy = { "oops", "f" }, ups = { "oops", "f" },
	wey = { "dude", "f" }, ["güey"] = { "dude", "f" }, guey = { "dude", "f" }, we = { "dude", "f" }, wy = { "dude", "f" },
	carnalito = { "lil bro", "f" }, compa = { "buddy", "f" }, pa = { "for", "f" }, pal = { "for the", "f" }, pos = { "well", "f" },
	ps = { "well", "f" }, ntp = { "don't worry", "f" }, nmms = { "no way", "f" }, nms = { "no way", "f" }, alv = { "damn", "f" },
	jsjs = { "lol", "f" }, jsjsjs = { "lol", "f" }, jajaja = { "hahaha", "f" }, jeje = { "hehe", "f" },
	-- rude (people say them; better to know)
	pinche = { "damn", "a" }, pendejo = { "idiot", "a" }, pendeja = { "idiot", "a" }, pendejada = { "stupid thing", "n" },
	["cabrón"] = { "dude", "f" }, cabron = { "dude", "f" }, culero = { "jerk", "a" }, mamada = { "nonsense", "n" }, mamadas = { "nonsense", "n" },
	chingadera = { "crap", "n" }, chingaderas = { "crap", "n" }, madrazo = { "big hit", "n" },
	putazo = { "huge hit", "n" }, verga = { "damn", "f" }, ojete = { "jerk", "a" }, ["huevón"] = { "lazy", "a" }, huevon = { "lazy", "a" },
	["güevón"] = { "lazy", "a" }, hueva = { "laziness", "n" }, flojera = { "laziness", "n" },
	bueno = { "good", "a" }, buenos = { "good", "a" },
})

phrases({
	["qué onda"] = "what's up", ["que onda"] = "what's up", ["q onda"] = "what's up", ["k onda"] = "what's up",
	["qué pedo"] = "what's up", ["que pedo"] = "what's up", ["q pedo"] = "what's up", ["qué rollo"] = "what's up",
	["que rollo"] = "what's up", ["qué hubo"] = "what's up", ["que hubo"] = "what's up", ["quiubo"] = "what's up",
	["quihubo"] = "what's up", ["qué tranza"] = "what's up", ["que tranza"] = "what's up", ["qué pex"] = "what's up",
	["que pex"] = "what's up", ["qué pasó"] = "what's up", ["qué padre"] = "how cool", ["que padre"] = "how cool",
	["está padre"] = "it's cool", ["esta padre"] = "it's cool", ["bien padre"] = "really cool", ["muy padre"] = "really cool",
	["qué chido"] = "how cool", ["que chido"] = "how cool", ["está chido"] = "it's cool", ["esta chido"] = "it's cool",
	["bien chido"] = "really cool", ["qué oso"] = "how embarrassing", ["que oso"] = "how embarrassing", ["qué gacho"] = "that sucks",
	["que gacho"] = "that sucks", ["está cañón"] = "it's tough", ["esta cañon"] = "it's tough", ["esta canon"] = "it's tough",
	["está de poca"] = "it's amazing", ["esta de poca"] = "it's amazing", ["de poca madre"] = "awesome",
	["no mames"] = "no way", ["no manches"] = "no way", ["no inventes"] = "no way", ["no jodas"] = "no way",
	["ni modo"] = "oh well", ["a poco"] = "really?", ["a poco sí"] = "really?", ["a poco si"] = "really?", ["a huevo"] = "hell yeah",
	["a güevo"] = "hell yeah", ["ahuevo"] = "hell yeah", ["sale y vale"] = "deal", ["sale pues"] = "ok then", ["va que va"] = "deal",
	["órale pues"] = "alright then", ["orale pues"] = "alright then", ["ándale pues"] = "ok then", ["andale pues"] = "ok then",
	["al rato"] = "later", ["al ratito"] = "in a bit", ["ahorita vengo"] = "be right back", ["ahorita voy"] = "coming",
	["ahorita no"] = "not right now", ["de volada"] = "real quick", ["en chinga"] = "fast", ["a todo gas"] = "full speed",
	["ahí se ve"] = "see ya", ["ahi se ve"] = "see ya", ["ahí nos vidrios"] = "see ya", ["ahi nos vidrios"] = "see ya",
	["nos vemos al rato"] = "see you later", ["ya me voy"] = "I'm heading out", ["ya estuvo"] = "that's it",
	["ya estás"] = "you got it", ["ya estas"] = "you got it", ["ya merito"] = "almost there", ["ya mero"] = "almost",
	["ya valió"] = "it's ruined", ["ya valio"] = "it's ruined", ["valió madre"] = "it's ruined", ["valio madre"] = "it's ruined",
	["vale madre"] = "it's worthless", ["me vale"] = "I don't care", ["me vale madre"] = "I don't care at all",
	["me vale verga"] = "I don't care at all", ["me late"] = "I like", ["me cae bien"] = "I like him", ["me caes bien"] = "I like you",
	["me cae mal"] = "I don't like him", ["me caes gordo"] = "you annoy me", ["no hay bronca"] = "no problem", ["no hay pedo"] = "no problem",
	["no pasa nada"] = "no worries", ["sin pedo"] = "no problem", ["cuál es el pedo"] = "what's the problem",
	["cual es el pedo"] = "what's the problem", ["qué pedo contigo"] = "what's wrong with you", ["estoy pedo"] = "I'm drunk",
	["está pedo"] = "he's drunk", ["estoy crudo"] = "I'm hungover", ["ando crudo"] = "I'm hungover", ["ando pedo"] = "I'm drunk",
	["vamos por unas chelas"] = "let's get some beers", ["unas chelas"] = "some beers", ["echar unas chelas"] = "have some beers",
	["echar desmadre"] = "party", ["echar la hueva"] = "laze around", ["qué hueva"] = "so boring", ["que hueva"] = "so boring",
	["me da hueva"] = "I can't be bothered", ["me da flojera"] = "I can't be bothered", ["qué flojera"] = "so boring",
	["se rifa"] = "rocks", ["te rifaste"] = "you nailed it", ["me rifé"] = "I nailed it", ["me rife"] = "I nailed it",
	["se rifó"] = "nailed it", ["se rifo"] = "nailed it", ["rifado"] = "skilled", ["está rifado"] = "he's skilled",
	["ponte las pilas"] = "get it together", ["pónganse las pilas"] = "get it together", ["echa aguas"] = "keep watch",
	["echar aguas"] = "keep watch", ["aguas con"] = "watch out for", ["me agüité"] = "I got bummed", ["me agüite"] = "I got bummed",
	["no te agüites"] = "don't be bummed", ["está de pelos"] = "it's great", ["esta de pelos"] = "it's great",
	["está del nabo"] = "it sucks", ["esta del nabo"] = "it sucks", ["qué pinche"] = "how damn", ["pinche wey"] = "damn dude",
	["hijo de su madre"] = "son of a gun", ["me saca de onda"] = "it throws me off", ["agarrar la onda"] = "get it",
	["agarras la onda"] = "you get it", ["buena onda"] = "cool", ["mala onda"] = "not cool", ["qué buena onda"] = "how cool",
	["qué mala onda"] = "that's not cool", ["eres buena onda"] = "you're cool", ["la neta"] = "honestly", ["neta"] = "seriously",
	["de neta"] = "for real", ["en serio"] = "seriously", ["cotorrear"] = "to hang out",
	["cotorreando"] = "hanging out", ["estoy chambeando"] = "I'm working", ["voy a chambear"] = "I'm going to work",
	["ando chambeando"] = "I'm working", ["tengo chamba"] = "I have work", ["sin lana"] = "broke", ["no tengo lana"] = "I'm broke",
	["ando bruja"] = "I'm broke", ["estoy bruja"] = "I'm broke", ["bien codo"] = "so stingy", ["la jefa"] = "my mom",
	["mi jefa"] = "my mom", ["mi jefe"] = "my dad", ["mis jefes"] = "my parents", ["la ruca"] = "my girl",
	["se me fue"] = "I lost", ["se me fueron"] = "I lost", ["se me olvidó"] = "I forgot", ["se me olvido"] = "I forgot",
	["se me pasó"] = "I missed it", ["se me paso"] = "I missed it", ["le damos"] = "we'll do it", ["le damos?"] = "shall we?",
	["merito"] = "almost", ["mero"] = "almost", ["ya mérito"] = "almost there", ["simón carnal"] = "yeah bro", ["sale carnal"] = "ok bro",
	["gracias carnal"] = "thanks bro", ["gracias wey"] = "thanks dude", ["arre"] = "ok", ["fierro"] = "let's go",
	["fierro pariente"] = "let's go buddy", ["échale"] = "go for it", ["echale"] = "go for it", ["échale ganas"] = "give it your all",
	["echale ganas"] = "give it your all", ["a darle"] = "let's do it", ["dale gas"] = "go for it", ["se me hace"] = "I think",
	["se me hace que"] = "I think", ["no sé qué onda"] = "I don't know what's going on", ["chido el addon"] = "cool addon",
})

-- whole-message replies where the slang meaning is the only sensible one
for k, v in pairs({
	aguas = "watch out!", sale = "ok / deal", va = "ok", sobres = "sure", mande = "what? / say again?", chale = "ugh / dang",
	orale = "alright!", andale = "come on! / exactly!", hijole = "oh man", chin = "dang", nel = "nope", simon = "yeah",
	neta = "seriously?", pues = "well...", arre = "ok", fierro = "let's go!", padre = "cool!", chido = "cool!",
	estabien = "ok", tabien = "ok", bueno = "ok / well", ok = "ok", vale = "ok",
}) do whole[k] = v end
