-- StuperTranslate engine: Spanish -> English (phrases, verb forms, words, a little grammar) and English -> Spanish.
local _, ns = ...
local W, V, P, EP, EW = ns.W, ns.V, ns.P, ns.EP, ns.EW

------------------------------------------------------------------------
-- Text helpers
------------------------------------------------------------------------

-- UTF-8 accented letters -> plain (ñ kept), inverted marks dropped
local ACCENTS = {
	["\195\161"] = "a", ["\195\169"] = "e", ["\195\173"] = "i", ["\195\179"] = "o", ["\195\186"] = "u", ["\195\188"] = "u",
	["\195\129"] = "a", ["\195\137"] = "e", ["\195\141"] = "i", ["\195\147"] = "o", ["\195\154"] = "u", ["\195\156"] = "u",
	["\195\145"] = "\195\177", ["\194\191"] = " ", ["\194\161"] = " ",
	["\195\160"] = "a", ["\195\168"] = "e", ["\195\172"] = "i", ["\195\178"] = "o", ["\195\185"] = "u",
}
local function Norm(s)
	s = s:gsub("[\194\195][\128-\191]", function(c) return ACCENTS[c] or c end)
	return s:lower()
end
ns.Norm = Norm

local function HasSpanishMarks(s)
	return s:find("\195[\161\169\173\179\186\177\145]") or s:find("\194[\191\161]")
end

------------------------------------------------------------------------
-- Detecting Spanish
------------------------------------------------------------------------

local ES_STRONG = {}
for w in ([[que de el la los las por para con una es esta estoy estas estamos pero como muy tambien porque hay yo tengo
	tienes tiene necesito necesitamos vamos hola gracias si del al lo mas ya aqui alli donde quien cuando ahora bueno buenas
	nosotros ellos ella usted ustedes mi tu su sus mis tus esto eso este ese esa nada algo todo todos alguien nadie puedo
	quiero voy vas va estan son soy eres fue era ser estar hacer tener poder ir y o pues entonces tmb tb xq pq q k jaja
	jajaja xd porfa xfa vale dale listo listos espera esperen ayuda falta mision mazmorra jefe tanque curar cura sanador
	grupo nivel misiones necesita bien mal hoy manana ayer gente aca ahi no se sabe tampoco siempre nunca otra otro ves
	veo mira hago hace hacemos ganas oye oigan perdon bienvenido saludos chicos amigo amigos genial vamo]]):gmatch("%S+") do
	ES_STRONG[w] = true
end
local EN_STRONG = {}
for w in ([[the and you is are i to of for with it that what have has this was were be been my your we they he she
	will would can could should do does did not dont don't im i'm its it's just get got like know think want need go going
	here there now then when where who why how all some any one ok thanks please sorry yes yeah hi hello lol gg wait pull
	tank heal heals healer boss mob mobs group party raid quest loot ready afk brb oom inv lfg lfm wtb wts a an on in at as
	so me no us up or if but by from out off too also very much more less one two three first last next back right left
	need needs drink eat run kill attack help come let lets res rez dps ty thx np kk]]):gmatch("%S+") do
	EN_STRONG[w] = true
end

-- Rough "is this Spanish?" check: Spanish-only words and accents vs English words.
local function Gloss(w)
	local e = W[w]
	if e then return e[1] end
	e = V[w]
	if e then return e[1] end
	return P[w]
end
function ns.IsSpanish(msg)
	local text = msg:gsub("|c%x%x%x%x%x%x%x%x|H.-|h.-|h|r", " "):gsub("|[cr]%x*", "")
	local n = Norm(text)
	local es, en, total, known = 0, 0, 0, 0
	for w in n:gmatch("[%a\195\177']+") do
		total = total + 1
		local enw = EN_STRONG[w]
		local g = Gloss(w)
		-- Evidence of Spanish: a word we know that isn't English and doesn't translate to itself ("tank", "boss", "ok")
		if not enw and (ES_STRONG[w] or (g and g:lower() ~= w)) then es = es + 1
		elseif enw and not ES_STRONG[w] then en = en + 1 end
		if g then known = known + 1 end
	end
	if HasSpanishMarks(text) then es = es + 2 end
	if total == 0 then return false end
	-- Short messages: a known Spanish phrase or a single strong Spanish word is enough
	local whole = n:gsub("[%p%s]+", " "):gsub("^ ", ""):gsub(" $", "")
	if total <= 3 and ((P[whole] and es >= 1) or (es >= 1 and en == 0)) then return true end
	return es >= 2 and es > en and known / total >= 0.5
end

------------------------------------------------------------------------
-- Spanish -> English
------------------------------------------------------------------------

local SUBJECT_PRONOUN = { yo = "I", ["t\195\186"] = "you", tu = "you", vos = "you", usted = "you", ud = "you", ["\195\169l"] = "he", el = "he",
	ella = "she", nosotros = "we", nosotras = "we", vosotros = "you all", ustedes = "you all", uds = "you all", ellos = "they", ellas = "they" }
local OBJECT_CLITIC = { me = "me", te = "you", lo = "it", la = "it", los = "them", las = "them", le = "him", les = "them", nos = "us", os = "you all", se = "" }
local REFLEXIVE_FOR = { me = "I", te = "you", nos = "we", os = "you all" }
local THIRD_SUBJECTS = { he = true, she = true, it = true, someone = true, everyone = true, ["no one"] = true, who = true, this = true,
	that = true, everything = true, nothing = true, something = true, each = true }

-- Words whose meaning depends on what follows: [word] = { default, if a noun/adjective follows, alone/at the end }
local AMBIG = {
	esta = { "is", "this", nounOnly = true }, estas = { "you are", "these", nounOnly = true }, este = { "this", "this", "east" }, estos = { "these", "these" },
	el = { "the", "the" }, tu = { "you", "your" }, si = { "if", "if", "yes" }, que = { "that", "that", "what" },
	como = { "like", "like", "how" }, para = { "for", "for", "stop" }, solo = { "only", "only", "alone" },
	mas = { "more", "more" }, bajo = { "under", "under", "low" }, sobre = { "on", "about" },
}

-- No "to" before an infinitive after these: "I can see", "let's go", "I'll heal"
local function NO_TO(t)
	return t:find("can'?t?$") or t:find("could$") or t:find("couldn't$") or t:find("should$") or t:find("shouldn't$")
		or t:find("will$") or t:find("won't$") or t:find("'ll$") or t:find("would$") or t:find("let's$") or t:find("let's not$")
		or t:find("must$") or t:find("let me$") or t:find("going to$") or t:find("have to$") or t:find("has to$") or t:find("need to$")
end
local MOTION = { "go", "goes", "going", "went", "come", "coming", "came", "arrive", "run", "fly", "walk", "jump", "back", "return", "leaving", "let's go" }
local function IsMotion(t)
	for _, m in ipairs(MOTION) do if t:find("%f[%a]" .. m .. "%f[%A]") or t:find("%f[%a]" .. m .. "$") then return true end end
end
local NEG_SWAP = { nothing = "anything", ["no one"] = "anyone", never = "ever", none = "any", neither = "either" }

local function IsNounish(w) local e = W[w]; return e and (e[2] == "n" or e[2] == "a") end

local function Tokenize(msg)
	-- Keep item/spell links intact; everything else is normalized and split into words and punctuation.
	local links = {}
	local s = msg:gsub("|c%x%x%x%x%x%x%x%x|H.-|h.-|h|r", function(l) links[#links + 1] = l; return " \1" .. #links .. "\1 " end)
	s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	local toks = {}
	local norm = Norm(s)
	for piece in norm:gmatch("%S+") do
		local link = piece:match("^\1(%d+)\1$")
		if link then
			toks[#toks + 1] = { link = links[tonumber(link)] }
		else
			-- split off punctuation (keeping it as its own token)
			for word, punct in piece:gmatch("([%w\195\177']*)([^%w\195\177']*)") do
				if word ~= "" then toks[#toks + 1] = { w = word } end
				if punct ~= "" then
					local p = punct:gsub("[^%.!%?,;:]", "")
					if p ~= "" then toks[#toks + 1] = { p = p:sub(1, 1) } end
				end
			end
		end
	end
	return toks
end

local function NextWord(toks, i)
	local t = toks[i]
	return t and t.w
end

-- English verb reading for a verb-form entry, given what came before.
local function VerbText(e, neg, prevOut, sentenceStart)
	local g, n, t, tn, kind = e[1], e[2], e[3], e[4], e[5]
	if kind == "f3" and t then
		local useThird = not sentenceStart and prevOut ~= nil
		if useThird then return neg and tn or t end
	end
	return neg and n or g
end

function ns.ToEnglish(msg)
	local toks = Tokenize(msg)
	local out = {}       -- { text=, pos= }
	local known, total = 0, 0
	local i = 1
	local sentenceStart = true
	local sentenceNeg = false
	local function emit(text, pos)
		if text and text ~= "" then out[#out + 1] = { text = text, pos = pos } end
	end
	local function lastWord()
		for k = #out, 1, -1 do if out[k].pos ~= "p" then return out[k] end end
	end
	while i <= #toks do
		local t = toks[i]
		if t.link then
			emit(t.link, "link"); sentenceStart = false; i = i + 1
		elseif t.p then
			emit(t.p, "p")
			if t.p ~= "," then sentenceStart = true; sentenceNeg = false end
			i = i + 1
		else
			total = total + 1
			local w = t.w
			local done = false
			-- 1. phrases, longest first (up to 6 words, not across punctuation)
			for len = 6, 1, -1 do
				local parts, ok = {}, true
				for k = 0, len - 1 do
					local tk = toks[i + k]
					if not tk or not tk.w then ok = false break end
					parts[#parts + 1] = tk.w
				end
				if ok then
					local key = table.concat(parts, " ")
					local ph = P[key]
					-- a single word that is also a verb form after "no" is handled as a verb instead
					if ph and not (len == 1 and V[w] and out[#out] and out[#out].neg) then
						emit(ph, "phrase"); known = known + len; total = total + len - 1
						i = i + len; done = true; sentenceStart = false
						break
					end
				end
			end
			if not done then
				local nxt, nxt2 = NextWord(toks, i + 1), NextWord(toks, i + 2)
				-- 2. "no" + (clitic) + verb -> negative verb
				if w == "no" and nxt and (V[nxt] or (OBJECT_CLITIC[nxt] and nxt2 and V[nxt2])) then
					local cl, vw = nil, nxt
					if OBJECT_CLITIC[nxt] and nxt2 and V[nxt2] then cl, vw = nxt, nxt2 end
					local e = V[vw]
					local txt = VerbText(e, true, lastWord(), sentenceStart)
					local obj = cl and OBJECT_CLITIC[cl]
					if cl and REFLEXIVE_FOR[cl] and txt:find("^" .. REFLEXIVE_FOR[cl] .. "[ ']") then obj = "" end
					emit(txt .. ((obj and obj ~= "") and (" " .. obj) or ""), "v")
					sentenceNeg = true
					known = known + (cl and 3 or 2); total = total + (cl and 2 or 1)
					i = i + (cl and 3 or 2)
				-- 3. object pronoun + verb -> verb + object ("lo tengo" -> "I have it", "me voy" handled by phrases)
				elseif OBJECT_CLITIC[w] and nxt and V[nxt] and V[nxt][5] ~= "pp"
					and not (W[nxt] and W[nxt][2] == "n" and (w == "la" or w == "las" or w == "los" or w == "lo")) then
					local e = V[nxt]
					local txt = VerbText(e, false, lastWord(), sentenceStart)
					local obj = OBJECT_CLITIC[w]
					if REFLEXIVE_FOR[w] and txt:find("^" .. REFLEXIVE_FOR[w] .. "[ ']") then obj = "" end
					emit(txt .. (obj ~= "" and (" " .. obj) or ""), "v")
					known = known + 2; total = total + 1
					i = i + 2
				-- 4. subject pronoun + verb -> drop the pronoun if the verb already says it; use "he needs" for 3rd person
				elseif SUBJECT_PRONOUN[w] and nxt and V[nxt] and not P[w] then
					local e = V[nxt]
					local subj = SUBJECT_PRONOUN[w]
					if e[5] == "f3" and e[3] then
						emit(subj .. " " .. e[3], "v")
					elseif e[5] == "f" then
						emit(e[1], "v")
					else
						emit(subj .. " " .. e[1], "v")
					end
					known = known + 2; total = total + 1
					i = i + 2
				else
					-- 5. single words: ambiguous ones by context, then words, then verbs
					local amb = AMBIG[w]
					local text, pos
					if amb then
						if not nxt then text = amb[3] or amb[1]
						elseif (amb.nounOnly and W[nxt] and W[nxt][2] == "n") or (not amb.nounOnly and (IsNounish(nxt) or (P[nxt] and not V[nxt]))) then text = amb[2]
						elseif w == "el" and V[nxt] then text = "he"
						else text = amb[1] end
						pos = "f"
					elseif W[w] and not (V[w] and (SUBJECT_PRONOUN[toks[i - 1] and toks[i - 1].w or ""])) then
						text, pos = W[w][1], W[w][2]
					elseif V[w] then
						local e = V[w]
						local prev = lastWord()
						text = VerbText(e, false, prev, sentenceStart)
						pos = "v"
						-- infinitive right after another verb: "quiero comer" -> "I want to eat"
						if e[5] == "inf" and prev and prev.pos == "v" and not prev.text:find(" to$") and not NO_TO(prev.text) then text = "to " .. text end
						if e[5] == "inf" and prev and (prev.text == "for") then prev.text = "to" end
					else
						-- plural of a known noun/adjective, or a word we don't know (kept as typed)
						local stem = w:match("^(.-)es$") or w:match("^(.-)s$")
						if stem and W[stem] and (W[stem][2] == "n" or W[stem][2] == "a") then
							text, pos = W[stem][1] .. (W[stem][2] == "n" and "s" or ""), W[stem][2]
						else
							text, pos = w, "?"
						end
					end
					if pos ~= "?" then known = known + 1 end
					-- "a" marking a person/creature object: "matar a los murlocs" -> "kill the murlocs"
					local prevW = lastWord()
					if w == "a" and prevW and prevW.pos == "v" and not IsMotion(prevW.text) and (nxt == "el" or nxt == "la" or nxt == "los" or nxt == "las" or nxt == "ese" or nxt == "esa" or nxt == "todos") then
						text = ""
					end
					-- after a negative verb, "nada/nadie/nunca" read as "anything/anyone/ever"
					if NEG_SWAP[text] and sentenceNeg then text = NEG_SWAP[text] end
					emit(text, pos)
					i = i + 1
				end
				sentenceStart = false
			end
		end
	end
	-- Spanish puts most adjectives after the noun: "tanque bueno" -> "good tank"
	for k = 1, #out - 1 do
		if out[k].pos == "n" and out[k + 1].pos == "a" then out[k], out[k + 1] = out[k + 1], out[k] end
	end
	-- Join, tidy spacing and articles
	local parts = {}
	for k, o in ipairs(out) do
		if o.pos == "p" then
			if #parts > 0 then parts[#parts] = parts[#parts] .. o.text else parts[1] = o.text end
		else
			parts[#parts + 1] = o.text
		end
	end
	local s = table.concat(parts, " ")
	s = s:gsub("%f[%w]a ([aeiouAEIOU])", "an %1"):gsub("%f[%w]A ([aeiouAEIOU])", "An %1")
	s = s:gsub("  +", " "):gsub("^ ", ""):gsub(" $", "")
	s = s:gsub("%f[%w]i%f[%W]", "I"):gsub("%f[%w]i'", "I'")
	s = s:gsub("the the ", "the "):gsub("to to ", "to ")
	return s, (total > 0 and known / total or 0)
end

------------------------------------------------------------------------
-- English -> Spanish (phrases first, then words)
------------------------------------------------------------------------

function ns.ToSpanish(msg)
	local links = {}
	local s = msg:gsub("|c%x%x%x%x%x%x%x%x|H.-|h.-|h|r", function(l) links[#links + 1] = l; return " \1" .. #links .. "\1 " end)
	local question = s:find("%?%s*$") ~= nil
	local words = {}
	for piece in s:lower():gmatch("%S+") do
		local link = piece:match("^\1(%d+)\1$")
		if link then words[#words + 1] = { link = links[tonumber(link)] }
		else
			local w, punct = piece:match("^(.-)([%.!%?,;:]*)$")
			w = w:gsub("[^%w']", "")
			if w ~= "" then words[#words + 1] = { w = w } end
			if punct ~= "" and punct:find(",") then words[#words + 1] = { p = "," } end
		end
	end
	local out = {}
	local i = 1
	while i <= #words do
		local t = words[i]
		if t.link then out[#out + 1] = t.link; i = i + 1
		elseif t.p then if #out > 0 then out[#out] = out[#out] .. "," end; i = i + 1
		else
			local done = false
			for len = 6, 1, -1 do
				local parts, ok = {}, true
				for k = 0, len - 1 do
					local tk = words[i + k]
					if not tk or not tk.w then ok = false break end
					parts[#parts + 1] = tk.w
				end
				if ok then
					local ph = EP[table.concat(parts, " ")]
					if ph then out[#out + 1] = ph; i = i + len; done = true break end
				end
			end
			if not done then
				out[#out + 1] = EW[t.w] or t.w
				i = i + 1
			end
		end
	end
	local r = table.concat(out, " "):gsub("  +", " ")
	r = r:gsub("^%s+", ""):gsub("%s+$", "")
	if question then
		r = r:gsub("[%?]+$", "")
		if not r:find("^\194\191") then r = "\194\191" .. r end
		r = r .. "?"
	end
	-- capitalize the first letter (ASCII only)
	r = r:gsub("^(\194\191?)(%l)", function(a, b) return a .. b:upper() end)
	return r
end
