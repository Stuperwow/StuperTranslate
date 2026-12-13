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
local function NormKeep(s)
	return (s:gsub("[\194\195][\128-\191]", function(c) return ACCENTS[c] or c end))
end
-- a word right after these is a name: "me llamo Sam", "soy Juan"
local NAME_CUE = { llamo = true, llama = true, llamas = true, lamo = true, yamo = true, soy = true }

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
EN_STRONG.me, EN_STRONG.a, EN_STRONG.no, EN_STRONG.so = nil, nil, nil, nil
for w in ([[is mine better worries worry pls plz rez res pst tips cool nice sure thing real there hello then them these those will
	would could should get got see saw know think time good bad great best worst well yeah yep nope lol omg wtf idk brb gtg ty thx
	sorry thanks hi hey bye come came going gone went done make made take took give gave want wanted said say tell told why who
	how when where which while really very much many more most some any every all just only also still again ever never always
	selling buying price cheap each per stack stacks boost run runs carry mats gold silver copper water food ports port tip tips
	dispel dispels decurse cleanse purge caster casters line sight
	sale sales today tonight ends ended deal deals pissed bro dude
	the and for with you your that this what need needs have had not but they them their our out up down off over about into
	from just like can will would should could there here when then than been being because it its it's i'm you're don't can't
	need kite kiting kited pull pulled pulling wait waiting ready lets let let's go going gonna wanna gotta one two three four
	five six seven eight nine first next last back after before again still yet already soon later now please pls thanks
	help drink eat food mob mobs adds add patrol pat wipe wiped rez res buff buffs debuff aggro threat taunt stun cc sheep
	trap kick interrupt range ranged melee pet pets heals healer healers tank tanks dps loot rolled roll need greed pass
	quest quests turn turned item items gear bag bags sell sold buy bought trade gold copper silver ore herb herbs skin leather
	know think thought sure maybe probably yes yeah ok okay nice cool great awesome sorry thank thanks welcome friend friends
	some any many much more most less few lot lots every each all both other another same different new old good bad better best
	way time day night today tomorrow yesterday week again sec min hour minute minutes second seconds moment while long short
	run running ran walk walking fly flying flight path town city zone map left right north south east west near far close
	inside outside around behind front top bottom side middle end start started finish finished done doing does did do
	who whom whose which why how where when what get gets getting got make makes making take takes taking give gives giving
	quest boss dead died die kill killed tank heal dps group raid guild join leave left right online offline afk inv invite pst]]):gmatch("%S+") do
	EN_STRONG[w] = true
end
-- words that are just as normal in English chat as in Spanish: never enough on their own
local BOTH = { no = true, la = true, me = true, a = true, so = true, se = true, si = true, ok = true, mas = true, mi = true, ya = true, lo = true, e = true, o = true, y = true }

------------------------------------------------------------------------
-- Misspellings: "cervesa", "vervesa", "nesesito", "aiuda" -> the dictionary word
------------------------------------------------------------------------
local function PKey(w)
	w = w:gsub("([^c])h", "%1"):gsub("^h", ""):gsub("qu([ei])", "k%1"):gsub("c([ei])", "s%1"):gsub("z", "s"):gsub("c", "k")
		:gsub("v", "b"):gsub("ll", "l"):gsub("x", "ks"):gsub("w", "gu"):gsub("i([aeou])", "y%1")
	local n
	repeat w, n = w:gsub("(%a)%1", "%1") until n == 0 -- double letters count once
	return w
end
local pkIndex, delIndex, phraseWords
local function BuildFuzzy()
	pkIndex, delIndex, phraseWords = {}, {}, {}
	for key in pairs(P) do for x in key:gmatch("%S+") do phraseWords[x] = true end end
	local function addDel(k, word)
		for i = 1, #k do
			local d = k:sub(1, i - 1) .. k:sub(i + 1)
			if delIndex[d] == nil then delIndex[d] = word elseif delIndex[d] ~= word then delIndex[d] = false end
		end
		if delIndex[k] == nil then delIndex[k] = word end
	end
	for word in pairs(W) do
		local k = PKey(word)
		if pkIndex[k] == nil then pkIndex[k] = word end
		if #k >= 4 then addDel(k, word) end
	end
	for word, e in pairs(V) do
		local k = PKey(word)
		if pkIndex[k] == nil then pkIndex[k] = word end
		if #k >= 5 and (e[5] == "inf" or e[5] == "f" or e[5] == "f3") and #word <= 10 then addDel(k, word) end
	end
end
-- Returns the dictionary word a misspelled word most likely means, or nil.
local function Fix(w)
	if #w < 4 or W[w] or V[w] or not w:find("^[%a\195\177]+$") then return nil end
	if not pkIndex then BuildFuzzy() end
	if phraseWords[w] then return nil end -- part of a known phrase ("ya merito", "ponte las pilas")
	local stem = w:match("^(.-)e?s$")
	if stem and (W[stem] or W[w:sub(1, -2)]) then return nil end -- plural of a known word ("morros")
	local k = PKey(w)
	if pkIndex[k] then return pkIndex[k] end
	if #k < 5 then return nil end
	local hit = delIndex[k]
	if hit then return hit end            -- a letter missing ("aiuda" -> "ayuda") or the same with a letter swapped
	for i = 1, #k do
		hit = delIndex[k:sub(1, i - 1) .. k:sub(i + 1)]
		-- an extra letter, or one wrong letter: check it really is just one letter off
		if hit then
			local hk = PKey(hit)
			if #hk == #k - 1 then return hit end
			if #hk == #k then
				local diff = 0
				for c = 1, #k do if k:sub(c, c) ~= hk:sub(c, c) then diff = diff + 1 end end
				if diff <= 1 then return hit end
			end
		end
	end
end
ns.Fix = Fix
function ns.PrepareFuzzy() if not pkIndex then BuildFuzzy() end end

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
	local n = NormKeep(text)
	local es, en, total, known, strict = 0, 0, 0, 0, 0
	local seen = {}
	local prev, first = nil, true
	for raw in n:gmatch("[%a\195\177\195\145']+") do
		local w = raw:lower()
		total = total + 1
		if #raw >= 2 and #raw <= 4 and not raw:find("%l") and not text:find("^[%u%s%p%d]+$") then
			total = total - 1; w = "" -- an acronym in an otherwise normal line ("LOS the casters", "LFM SM")
		end
		local enw = EN_STRONG[w]
		local g = Gloss(w)
		local fuzzy = false
		if not g and not enw and w ~= "" then
			local f = Fix(w)
			if f then
				g, fuzzy = Gloss(f), true
				-- a long misspelled Spanish word ("cervesa", "nesesito") is decent evidence; a short one
				-- is too easily an English word one letter off ("kite" ~ "quite")
				if #w >= 6 then
					es = es + 1
					if not seen[w] then strict = strict + 1; seen[w] = true end
				else
					es = es + 0.5
				end
			elseif (prev and NAME_CUE[prev]) or (raw:find("^%u") and not first) then total = total - 1 end -- a name
		end
		prev, first = w, false
		-- Evidence of Spanish: a word we know that isn't English and doesn't translate to itself ("tank", "boss", "ok")
		if fuzzy then
			-- counted above
		elseif not enw and (ES_STRONG[w] or (g and g:lower() ~= w)) then
			es = es + 1
			if not BOTH[w] and not seen[w] then strict = strict + 1 end
			seen[w] = true
		elseif enw and not ES_STRONG[w] then en = en + 1 end
		if g then known = known + 1 end
	end
	if total <= 0 then total = 1 end
	if HasSpanishMarks(text) then es = es + 2 end
	if total == 0 then return false end
	-- Short messages: a known Spanish phrase or a single strong Spanish word is enough
	local whole = n:gsub("[%p%s]+", " "):gsub("^ ", ""):gsub(" $", "")
	local compact = whole:lower():gsub(" ", "")
	if ns.WHOLE_EXTRA and ns.WHOLE_EXTRA[compact] then return true end -- "sale", "aguas", "mande" on their own
	if total <= 3 and strict >= 1 and ((P[whole] and es >= 1) or (es >= 1 and en == 0)) then return true end
	if strict < 1 then return false end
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
	mas = { "more", "more" }, mucho = { "a lot", "a lot of", "a lot" }, mucha = { "a lot", "a lot of", "a lot" },
	muchos = { "many", "a lot of", "a lot" }, muchas = { "many", "a lot of", "a lot" }, bajo = { "under", "under", "low" }, sobre = { "on", "about" },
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
	local norm = NormKeep(s)
	local sentenceFirst = true
	for piece in norm:gmatch("%S+") do
		local link = piece:match("^\1(%d+)\1$")
		if link then
			toks[#toks + 1] = { link = links[tonumber(link)] }
		else
			-- split off punctuation (keeping it as its own token)
			for raw, punct in piece:gmatch("([%w\195\177\195\145']*)([^%w\195\177\195\145']*)") do
				if raw ~= "" then
					local word = raw:lower():gsub("\195\145", "\195\177")
					local prev = toks[#toks] and toks[#toks].w
					local cued = prev and (NAME_CUE[prev] or prev == "es")
					local unknown = not W[word] and not V[word] and not P[word]
					local fixed = (not EN_STRONG[word] and not cued and Fix(word))
					local isName = unknown and not fixed and (cued or (raw:find("^%u") and not sentenceFirst))
					toks[#toks + 1] = { w = fixed or word, name = isName and raw or nil }
					sentenceFirst = false
				end
				if punct ~= "" then
					local p = punct:gsub("[^%.!%?,;:]", "")
					if p ~= "" then toks[#toks + 1] = { p = p:sub(1, 1) }; if p:find("[%.!%?]") then sentenceFirst = true end end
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

local WHOLE = { llamo = "(my name's) - correcting the spelling", lamo = "(my name's)" }
function ns.ToEnglish(msg)
	local whole = Norm(msg):gsub("[%p%s]+", "")
	local extra = ns.WHOLE_EXTRA and ns.WHOLE_EXTRA[whole]
	if WHOLE[whole] or extra then return WHOLE[whole] or extra, 1 end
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
					local after = toks[i + len] and toks[i + len].w
					if ph and parts[len] == "bien" and after and W[after] and W[after][2] == "a" then ph = nil end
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
				elseif SUBJECT_PRONOUN[w] and nxt and V[nxt] and not P[w] and not (w == "el" and W[nxt] and W[nxt][2] == "n") then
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
						elseif w == "el" and V[nxt] and not (W[nxt] and W[nxt][2] == "n") then text = "he"
						else text = amb[1] end
						pos = "f"
					elseif w == "bien" and nxt and W[nxt] and W[nxt][2] == "a" then
						text, pos = "really", "f"
					elseif W[w] and not (V[w] and SUBJECT_PRONOUN[toks[i - 1] and toks[i - 1].w or ""]
						and not (toks[i - 1].w == "el" and W[w][2] == "n")) then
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
						elseif t.name then
							text, pos = t.name, "name"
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

------------------------------------------------------------------------
-- English -> Spanish: phrases first, then a small grammar (subjects, ser/estar, verb
-- conjugation, object pronouns, articles with gender, adjective order).
------------------------------------------------------------------------
local EV, EVF, EN, EA, EW = ns.EV or {}, ns.EVF or {}, ns.EN or {}, ns.EA or {}, ns.EW or {}

local CONTRACT = {
	["i'm"] = "i am", im = "i am", ["you're"] = "you are", youre = "you are", ["we're"] = "we are", ["they're"] = "they are",
	theyre = "they are", ["he's"] = "he is", ["she's"] = "she is", ["it's"] = "it is", ["that's"] = "that is", thats = "that is",
	["what's"] = "what is", whats = "what is", ["where's"] = "where is", wheres = "where is", ["who's"] = "who is", ["there's"] = "there is",
	["here's"] = "here is", ["how's"] = "how is", ["don't"] = "do not", dont = "do not", ["doesn't"] = "does not", doesnt = "does not",
	["didn't"] = "did not", didnt = "did not", ["can't"] = "can not", cant = "can not", cannot = "can not", ["won't"] = "will not",
	["wouldn't"] = "would not", ["couldn't"] = "could not", ["shouldn't"] = "should not", ["isn't"] = "is not", isnt = "is not",
	["aren't"] = "are not", arent = "are not", ["wasn't"] = "was not", ["weren't"] = "were not", ["haven't"] = "have not",
	["hasn't"] = "has not", ["i'll"] = "i will", ["you'll"] = "you will", ["we'll"] = "we will", ["they'll"] = "they will",
	["he'll"] = "he will", ["she'll"] = "she will", ["it'll"] = "it will", ["i've"] = "i have", ["we've"] = "we have",
	["you've"] = "you have", ["they've"] = "they have", ["i'd"] = "i would", ["you'd"] = "you would", ["let's"] = "let us", lets = "let us",
	wanna = "want to", gonna = "going to", gotta = "have to", u = "you", ur = "your", r = "are", ya = "you", pls = "please",
	plz = "please", ["y'all"] = "you all", yall = "you all", cuz = "because", bc = "because", tho = "though", rn = "right now",
	ive = "i have", ill = nil, theres = "there is",
}
local function Expand(text)
	local out = {}
	for w in text:gmatch("%S+") do
		local e = CONTRACT[w]
		if e then for x in e:gmatch("%S+") do out[#out + 1] = x end else out[#out + 1] = w end
	end
	return out
end

-- English phrases, keyed by their expanded words ("i'll tank" -> "i will tank")
local EP2 = {}
for k, v in pairs(ns.EP or {}) do
	local key = table.concat(Expand(k:gsub("[%.!%?,]", "")), " ")
	if not key:find("^the ") and not key:find("^an? ") then EP2[key] = v end -- noun phrases are better built by the grammar
end

local SER = { pres = { "soy", "eres", "es", "somos", "sois", "son" }, past = { "era", "eras", "era", "éramos", "erais", "eran" } }
local ESTAR = { pres = { "estoy", "estás", "está", "estamos", "estáis", "están" }, past = { "estaba", "estabas", "estaba", "estábamos", "estabais", "estaban" } }
local IR = { "voy", "vas", "va", "vamos", "vais", "van" }
local HABER = { "he", "has", "ha", "hemos", "habéis", "han" }
local IOBJ = { "me", "te", "le", "nos", "os", "les" }
local SUBJ = { i = 1, you = 2, he = 3, she = 3, it = 3, we = 4, they = 6 }
local SUBJ_SAY = { he = "él", she = "ella" }
local OBJ = { me = "me", you = "te", him = "lo", her = "la", it = "lo", us = "nos", them = "los" }
local PREP_PRON = { me = "mí", you = "ti", him = "él", her = "ella", it = "eso", us = "nosotros", them = "ellos" }
local ESTAR_WORDS = {}
for w in ([[here there ready tired busy back afk oom dead alive ok okay fine good bad sick full lost home close near far sleepy
	drunk bored mad angry happy sad sure done finished late early online offline away free broken stuck down up low high awake asleep
	in at on with near behind out inside outside around coming going leaving playing working eating sleeping waiting]]):gmatch("%S+") do
	ESTAR_WORDS[w] = true
end
local ESTAR_GOOD = { good = "bien", fine = "bien", ok = "bien", okay = "bien", bad = "mal", here = "aquí", there = "allí", home = "en casa",
	back = "de vuelta", afk = "ausente", oom = "sin maná", online = "conectado", offline = "desconectado", away = "fuera", late = "tarde",
	early = "temprano", up = "arriba", down = "abajo", low = "bajo", high = "alto" }
local MODAL = { can = "poder", could = "poder", should = "deber", must = "deber", might = "poder", may = "poder" }
-- "want to X", "have to X", ...: conjugate the first verb, then a joining word, then the infinitive
local TO_VERB = { want = "", need = "", have = " que", ["has"] = " que", had = " que", try = "", like = "", love = "", hate = "",
	forget = "", forgot = "", start = " a", begin = " a", learn = " a", wanted = "", needed = "", tried = "", going = " a", plan = "",
	hope = "", stop = " de" }
local DET = {
	the = { "el", "la", "los", "las" }, a = { "un", "una", "unos", "unas" }, an = { "un", "una", "unos", "unas" },
	my = { "mi", "mi", "mis", "mis" }, your = { "tu", "tu", "tus", "tus" }, his = { "su", "su", "sus", "sus" },
	their = { "su", "su", "sus", "sus" }, its = { "su", "su", "sus", "sus" },
	our = { "nuestro", "nuestra", "nuestros", "nuestras" }, this = { "este", "esta", "estos", "estas" },
	that = { "ese", "esa", "esos", "esas" }, these = { "estos", "estas", "estos", "estas" }, those = { "esos", "esas", "esos", "esas" },
	some = { "algún", "alguna", "algunos", "algunas" }, any = { "algún", "alguna", "algunos", "algunas" },
	every = { "cada", "cada", "todos los", "todas las" }, each = { "cada", "cada", "cada", "cada" },
	another = { "otro", "otra", "otros", "otras" }, other = { "otro", "otra", "otros", "otras" },
	many = { "muchos", "muchas", "muchos", "muchas" }, more = { "más", "más", "más", "más" },
	no = { "ningún", "ninguna", "ningunos", "ningunas" },
}
-- adjectives that go before the noun, by masc / fem / masc pl / fem pl
local PRE_ADJ = {
	good = { "buen", "buena", "buenos", "buenas" }, bad = { "mal", "mala", "malos", "malas" }, great = { "gran", "gran", "grandes", "grandes" },
	first = { "primer", "primera", "primeros", "primeras" }, last = { "último", "última", "últimos", "últimas" },
	next = { "próximo", "próxima", "próximos", "próximas" }, other = { "otro", "otra", "otros", "otras" },
	much = { "mucho", "mucha", "muchos", "muchas" }, ["lot of"] = { "mucho", "mucha", "muchos", "muchas" },
	few = { "pocos", "pocas", "pocos", "pocas" }, little = { "poco", "poca", "pocos", "pocas" }, same = { "mismo", "misma", "mismos", "mismas" },
	all = { "todo el", "toda la", "todos los", "todas las" }, new = { "nuevo", "nueva", "nuevos", "nuevas" },
}
local WH = { what = "qué", where = "dónde", who = "quién", when = "cuándo", why = "por qué", how = "cómo", which = "cuál" }
local PREP = { ["for"] = "para", with = "con", without = "sin", of = "de", from = "de", ["in"] = "en", at = "en", on = "en",
	about = "sobre", near = "cerca de", behind = "detrás de", after = "después de", before = "antes de", by = "por", ["until"] = "hasta" }

local function Inflect(adj, g, pl)
	local a = adj
	if g == "f" then
		if a:find("o$") then a = a:sub(1, -2) .. "a"
		elseif a:find("ón$") then a = a:gsub("ón$", "ona")
		elseif a:find("or$") then a = a .. "a" end
	end
	if pl then
		if a:find("[aeiouáéíóú]$") then a = a .. "s"
		elseif a:find("z$") then a = a:sub(1, -2) .. "ces"
		else a = a:gsub("([áéíóú])(%a)$", function(v, c) return ({ ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u" })[v] .. c end) .. "es" end
	end
	return a
end

-- put the written accent a word needs once a pronoun is attached (ayuda + me -> ayúdame)
local ACC = { a = "á", e = "é", i = "í", o = "ó", u = "ú" }
local function Stress(w)
	if w:find("\195[\161\169\173\179\186]") then return w end
	local groups = {}
	local i = 1
	while i <= #w do
		if w:sub(i, i):match("[aeiou]") then
			local j = i
			while j < #w and w:sub(j + 1, j + 1):match("[aeiou]") and not (w:sub(j, j):match("[aeo]") and w:sub(j + 1, j + 1):match("[aeo]")) do j = j + 1 end
			groups[#groups + 1] = { i, j }
			i = j + 1
		else
			i = i + 1
		end
	end
	if #groups < 2 then return w end
	local g = groups[w:sub(-1):match("[aeiouns]") and #groups - 1 or #groups]
	local pos = g[2]
	for k = g[1], g[2] do if w:sub(k, k):match("[aeo]") then pos = k end end
	return w:sub(1, pos - 1) .. ACC[w:sub(pos, pos)] .. w:sub(pos + 1)
end

local function Plural(es)
	if es:find("[aeiouáéíóú]$") then return es .. "s" end
	if es:find("z$") then return es:sub(1, -2) .. "ces" end
	if es:find("s$") or es:find("x$") then return es end
	return es .. "es"
end

function ns.ToSpanish(msg)
	local links = {}
	local s = msg:gsub("|c%x%x%x%x%x%x%x%x|H.-|h.-|h|r", function(l) links[#links + 1] = l; return " \1" .. #links .. "\1 " end)
	local question = s:find("%?%s*$") ~= nil
	-- tokens: words (expanded), links, punctuation
	local T = {}
	for piece in s:lower():gsub("’", "'"):gmatch("%S+") do
		local link = piece:match("^\1(%d+)\1$")
		if link then T[#T + 1] = { link = links[tonumber(link)] }
		else
			local w, punct = piece:match("^(.-)([%.!%?,;:]*)$")
			w = w:gsub("[^%w'%-]", "")
			if w ~= "" then
				for _, x in ipairs(Expand(w)) do
					x = x:gsub("'s$", ""):gsub("^'+", ""):gsub("'+$", "")
					if x ~= "" then T[#T + 1] = { w = x } end
				end
			end
			if punct ~= "" then T[#T + 1] = { p = punct:find(",") and "," or punct:sub(1, 1) } end
		end
	end
	local function W(k) local t = T[k]; return t and t.w end

	local out = {}
	local function emit(x) if x and x ~= "" then out[#out + 1] = x end end

	-- sentence state
	local subj, neg, tense, mode, clauseStart, plCmd, subjG, clauseNeg, keepStart
	local afterVerb = false
	local ANIMATE = {}
	for x in ("boss bosses tank tanks healer healers player players friend friends mage priest warrior hunter rogue druid shaman paladin warlock guy guys people leader mob mobs enemy enemies npc"):gmatch("%S+") do ANIMATE[x] = true end
	local function reset() subj, neg, tense, mode, clauseStart, subjG, clauseNeg = nil, false, "pres", nil, true, "m", false end
	reset()
	plCmd = (" " .. s:lower() .. " "):find("[ ,]guys[ ,%.!%?]") or (" " .. s:lower() .. " "):find(" everyone") or (" " .. s:lower() .. " "):find(" y'?all ") or (" " .. s:lower() .. " "):find(" all of you")

	local function isVerb(k) local w = W(k); return w and (EVF[w] or MODAL[w] or w == "will" or w == "do" or w == "does" or w == "did"
		or w == "am" or w == "is" or w == "are" or w == "was" or w == "were") end

	-- noun phrase from k: [det] [adj...] noun ; returns text, gender, plural, next index (or nil)
	local function NP(k, defArticle)
		local det, pre, post = nil, {}, {}
		local j = k
		if W(j) and DET[W(j)] and not (W(j) == "that" and isVerb(j + 1)) then det = DET[W(j)]; j = j + 1 end
		if W(j) == "all" and W(j + 1) == "the" then pre[#pre + 1] = "all"; j = j + 2; det = DET.the end
		local guard = 0
		while W(j) and guard < 4 do
			guard = guard + 1
			local w = W(j)
			local two = W(j + 1) and (w .. " " .. W(j + 1))
			if two and EN[two] then break end
			if (PRE_ADJ[w] or EA[w]) and not EN[w] and W(j + 1) and (EN[W(j + 1)] or EA[W(j + 1)] or PRE_ADJ[W(j + 1)]) then
				if PRE_ADJ[w] then pre[#pre + 1] = w else post[#post + 1] = EA[w] end
				j = j + 1
			else break end
		end
		local w = W(j)
		if not w then return nil end
		local two = W(j + 1) and (w .. " " .. W(j + 1))
		local n, len = nil, 1
		if two and EN[two] then n, len = EN[two], 2 elseif EN[w] then n = EN[w] end
		if not n then return nil end
		if not det and #pre == 0 and #post == 0 and EVF[w] and (W(j + 1) and (OBJ[W(j + 1)] or DET[W(j + 1)])) then return nil end -- "help me", "kill the boss": a verb
		local g, pl = n[2], n[3] == 1
		local gi = (g == "f" and 2 or 1) + (pl and 2 or 0)
		local parts = {}
		if det then parts[#parts + 1] = det[gi] elseif defArticle then parts[#parts + 1] = DET.the[gi] end
		for _, a in ipairs(pre) do parts[#parts + 1] = PRE_ADJ[a][gi] end
		parts[#parts + 1] = n[1]
		for _, a in ipairs(post) do parts[#parts + 1] = Inflect(a, g, pl) end
		local txt = table.concat(parts, " ")
		local indefinite = det == DET.a or det == DET.an or det == DET.some or det == DET.any or det == DET.no or det == DET.many or det == DET.more
		if afterVerb and det and not indefinite and ANIMATE[two and EN[two] and two or w] then txt = "a " .. txt end
		return txt, g, pl, j + len
	end

	local function person() return subj or 3 end
	local function withNeg(x) if neg then neg = false; clauseNeg = true; return "no " .. x end return x end
	local NEG_WORD = { anything = "nada", anyone = "nadie", anybody = "nadie", ever = "nunca", any = "ningún" }
	local INDEF = { someone = { "alguien", 3 }, somebody = { "alguien", 3 }, anyone = { "alguien", 3 }, anybody = { "alguien", 3 },
		everyone = { "todos", 6 }, everybody = { "todos", 6 }, nobody = { "nadie", 3 }, ["no one"] = { "nadie", 3 } }
	local INTERJ = {}
	for x in ("thanks thank ty thx please sorry hi hey hello bye ok okay yes yeah yep no nope lol haha gg wp np welcome congrats grats wow oops"):gmatch("%S+") do INTERJ[x] = true end
	local ADV = { auto = true, just = true, really = true, also = true, quickly = true, still = true, never = true, always = true, all = true, ["not"] = true }

	-- a verb whose English base is `base` at token k; returns next index
	local function Verb(base, tag, k)
		local e = EV[base]
		local nxt = k + #({ base:match("%S+") }) -- one token per word of a two-word base ("look for")
		if base:find(" ") then nxt = k + 2 else nxt = k + 1 end
		-- like / love: "me gusta la cerveza"
		if base == "like" or base == "love" then
			local p = person()
			local v = base == "like" and "gust" or "encant"
			local _, _, pl = NP(nxt)
			local form = (tag == "p" or tense == "past") and (pl and "aron" or "ó") or (pl and "an" or "a")
			emit(withNeg(IOBJ[p] .. " " .. v .. form))
			mode, tense = nil, "pres"
			if W(nxt) == "to" then mode = "inf"; return nxt + 1 end
			local txt, _, _, after = NP(nxt, true)
			if txt then emit(txt); return after end
			return nxt
		end
		if not e then emit(EW[base] or base); return nxt end
		local clitic = W(nxt) and OBJ[W(nxt)]
		if clitic and W(nxt) == "her" and W(nxt + 1) and (EN[W(nxt + 1)] or EA[W(nxt + 1)]) then clitic = nil end -- "her bag"
		if clitic then nxt = nxt + 1 end
		local p = person()
		local form, attach
		if mode == "inf" or mode == "modal" then
			form = e[1]; attach = true
		elseif mode == "fut" then
			emit(withNeg(IR[p] .. " a")); form = e[1]; attach = true
		elseif mode == "perf" then
			emit(withNeg((clitic and (clitic .. " ") or "") .. HABER[p] .. " " .. e[19])); mode = nil; clauseStart = false; return nxt
		elseif tag == "g" then
			form = e[18]; attach = true
		elseif tag == "p" or tag == "n" or tense == "past" then
			form = e[7 + p]
		elseif subj then
			form = e[1 + p]
		else
			-- no subject: a command
			if neg then
				neg = false
				emit("no " .. (clitic and (clitic .. " ") or "") .. (plCmd and e[17] or e[16]))
				mode = nil; clauseStart = false; return nxt
			end
			form = plCmd and e[15] or e[14]; attach = "cmd"
		end
		if clitic then
			if attach then form = (attach == true and form:find("ndo$") or attach == "cmd") and (Stress(form) .. clitic) or (form .. clitic)
			else form = clitic .. " " .. form end
		end
		emit(withNeg(form))
		mode, clauseStart = nil, false
		afterVerb = true
		-- "want to go": the next verb is an infinitive
		local tv = TO_VERB[base] or TO_VERB[W(k)]
		if tv and W(nxt) == "to" and (isVerb(nxt + 1) or (ADV[W(nxt + 1) or ""] and isVerb(nxt + 2))) then
			if tv ~= "" then out[#out] = out[#out] .. tv end
			mode = "inf"; return (isVerb(nxt + 1) and nxt + 1) or nxt + 2
		end
		-- "wait for the tank" -> "esperen al tanque", "look at", "listen to"
		local vp = ({ wait = "for", look = "at", listen = "to", ask = "for" })[base]
		if vp and W(nxt) == vp and not PREP_PRON[W(nxt + 1) or ""] then
			if base == "wait" then out[#out] = out[#out] .. " a" end
			return nxt + 1
		end
		return nxt
	end

	local i = 1
	while i <= #T do
		local t = T[i]
		local wasAfterVerb = afterVerb
		afterVerb = false
		if wasAfterVerb and t.w and (DET[t.w] or EN[t.w] or PRE_ADJ[t.w] or EA[t.w]) then afterVerb = true end
		if t.link then emit(t.link); i = i + 1; clauseStart = false
		elseif t.p then
			if #out > 0 then out[#out] = out[#out] .. (t.p == "?" and "" or t.p) end
			if t.p ~= "," then reset() else clauseStart = true; subj = nil end
			i = i + 1
		else
			local w = t.w
			local done = false
			-- phrases (two words or more), only where a phrase can start
			for len = 6, 2, -1 do
				if mode or subj or w == "let" then break end
				local parts, ok = {}, true
				for k = 0, len - 1 do
					local x = W(i + k)
					if not x then ok = false break end
					parts[#parts + 1] = x
				end
				if ok then
					local ph = EP2[table.concat(parts, " ")]
					if ph then emit(withNeg(ph)); i = i + len; done = true; clauseStart = false break end
				end
			end
			if not done then
				local nx = W(i + 1)
				if (w == "you" and (nx == "all" or nx == "guys")) then
					subj = 6; plCmd = true; i = i + 2
				elseif w == "let" and nx == "us" then
					if W(i + 2) == "go" and isVerb(i + 3) then emit("vamos a"); mode = "inf"; i = i + 3
					elseif W(i + 2) == "go" then emit("vamos"); i = i + 3
					elseif isVerb(i + 2) then emit("vamos a"); mode = "inf"; i = i + 2
					else emit("vamos"); i = i + 2 end
				elseif w == "let" and nx == "me" then
					emit("déjame"); mode = "inf"; i = i + 2
				elseif w == "there" and (nx == "is" or nx == "are" or nx == "was" or nx == "were") then
					emit(withNeg((nx == "was" or nx == "were") and "había" or "hay")); i = i + 2
					if W(i) == "not" then out[#out] = "no " .. out[#out]; i = i + 1 end
					clauseStart = false
				elseif w == "a" and nx == "lot" then
					if W(i + 2) == "of" then
						local txt, g, pl, after = NP(i + 3)
						if txt then emit(PRE_ADJ.much[(g == "f" and 2 or 1) + (pl and 2 or 0)] .. " " .. txt); i = after else emit("mucho"); i = i + 3 end
					else emit("mucho"); i = i + 2 end
				elseif (w == "one" or w == "1") and nx == "more" and NP(i + 2) then
					local txt, g, pl, after = NP(i + 2)
					emit((g == "f" and "una " or "un ") .. txt .. " más"); i = after
				elseif w == "right" and nx == "now" then emit("ahora mismo"); i = i + 2
				elseif w == "how" and (nx == "many" or nx == "much") then
					local txt, g, pl, after = NP(i + 2)
					local q = ({ "cuánto", "cuánta", "cuántos", "cuántas" })[(g == "f" and 2 or 1) + ((nx == "many") and 2 or 0)]
					if not question then q = q:gsub("\195\161", "a") end
					emit(q); i = i + 2
					if txt then emit(txt); i = after end
				elseif w == "not" then neg = true; i = i + 1
				elseif INTERJ[w] and EW[w] then emit(EW[w]); i = i + 1
				elseif (w == "do" or w == "does" or w == "did") and (nx == "not" or SUBJ[nx or ""]) then
					if w == "did" then tense = "past" end
					if nx == "not" then neg = true; i = i + 2
					else subj = SUBJ[nx]; i = i + 2 end
				elseif w == "will" or w == "would" then
					if SUBJ[nx or ""] then subj = SUBJ[nx]; i = i + 1 end
					if W(i + 1) == "not" then neg = true; i = i + 1 end
					mode = (w == "will") and "fut" or nil
					i = i + 1
				elseif INDEF[w] and isVerb(i + 1) then
					emit(INDEF[w][1]); subj = INDEF[w][2]; i = i + 1
				elseif MODAL[w] and (isVerb(i + 1) or nx == "not" or SUBJ[nx or ""] or (INDEF[nx or ""] and isVerb(i + 2))) then
					if SUBJ[nx or ""] then subj = SUBJ[nx]; i = i + 1
					elseif INDEF[nx or ""] then emit(INDEF[nx][1]); subj = INDEF[nx][2]; i = i + 1 end
					local e = EV[MODAL[w]] or EV.can
					local p = person()
					local f
					if w == "should" or w == "must" then f = ({ "debería", "deberías", "debería", "deberíamos", "deberíais", "deberían" })[p]
					elseif w == "could" and question then f = ({ "podría", "podrías", "podría", "podríamos", "podríais", "podrían" })[p]
					else f = e and e[1 + p] or "puedo" end
					if W(i + 1) == "not" then neg = true; i = i + 1 end
					emit(withNeg(f)); mode = "modal"; clauseStart = false
					i = i + 1
				elseif w == "am" or w == "is" or w == "are" or w == "was" or w == "were" or w == "be" then
					local past = (w == "was" or w == "were")
					if SUBJ[nx or ""] and W(i + 2) then subj = SUBJ[nx]; if nx == "she" then subjG = "f" end; i = i + 1; nx = W(i + 1) end
					if not subj then subj = (w == "am") and 1 or (w == "are" or w == "were") and 6 or 3 end
					local j = i + 1
					if W(j) == "not" then neg = true; j = j + 1 end
					local adv = nil
					if W(j) == "very" or W(j) == "so" or W(j) == "really" or W(j) == "too" or W(j) == "all" or W(j) == "still" or W(j) == "almost" then
						adv = ({ very = "muy", so = "muy", really = "muy", too = "demasiado", all = "todos", still = "todavía", almost = "casi" })[W(j)]; j = j + 1
					end
					local nw = W(j)
					local p = person()
					local whereQ = out[#out] == "dónde" or out[#out] == "donde"
					local pl = p >= 4
					if nw == "out" and W(j + 1) == "of" then
						if W(j + 2) == "mana" then emit(withNeg(({ "tengo", "tienes", "tiene", "tenemos", "tenéis", "tienen" })[p]) .. " maná"); i = j + 3
							if not clauseNeg then out[#out] = "no " .. out[#out] end
						else emit(withNeg((past and ESTAR.past or ESTAR.pres)[p]) .. " sin"); i = j + 2 end
					elseif nw == "going" and W(j + 1) == "to" then
						emit(withNeg(IR[p] .. " a")); mode = "inf"; i = j + 2
					elseif nw and EVF[nw] and EVF[nw]:find("|g$") then
						emit(withNeg((past and ESTAR.past or ESTAR.pres)[p])); if adv then emit(adv) end
						i = Verb(EVF[nw]:match("^(.-)|"), "g", j)
					elseif whereQ then
						emit(withNeg((past and ESTAR.past or ESTAR.pres)[p])); i = j
					elseif nw and (ESTAR_WORDS[nw] or (EVF[nw] and EVF[nw]:find("|[pn]$") and not EA[nw])) then
						emit(withNeg((past and ESTAR.past or ESTAR.pres)[p])); if adv then emit(adv) end
						if PREP[nw] or nw == "with" then i = j
						elseif ESTAR_GOOD[nw] then emit(ESTAR_GOOD[nw]); i = j + 1
						elseif EA[nw] then emit(Inflect(EA[nw], subjG, pl)); i = j + 1
						elseif EVF[nw] then local e = EV[EVF[nw]:match("^(.-)|")]; emit(e and Inflect(e[19], subjG, pl) or nw); i = j + 1
						else emit(EW[nw] or nw); i = j + 1 end
					else
						emit(withNeg((past and SER.past or SER.pres)[p])); if adv then emit(adv) end
						if nw and EA[nw] and not EN[nw] then emit(Inflect(EA[nw], subjG, pl)); i = j + 1 else i = j end
					end
					clauseStart = false
				elseif (w == "have" or w == "has" or w == "had") and W(i + 1) and EVF[W(i + 1)] and EVF[W(i + 1)]:find("|[pn]$") then
					mode = "perf"; i = i + 1
				elseif SUBJ[w] and (isVerb(i + 1) or (nx == "not") or (W(i + 1) and (W(i + 1) == "really" or W(i + 1) == "just" or W(i + 1) == "also" or W(i + 1) == "still" or W(i + 1) == "never" or W(i + 1) == "always"))) then
					subj = SUBJ[w]
					if w == "she" then subjG = "f" end
					emit(SUBJ_SAY[w])
					i = i + 1
				elseif w == "to" then
					if isVerb(i + 1) then mode = "inf"
					elseif ADV[nx or ""] and isVerb(i + 2) then mode = "inf"; i = i + 1
					else
						local txt, _, _, after = NP(i + 1, false)
						if txt then emit("a " .. txt); i = after - 1 elseif PREP_PRON[nx or ""] then emit("a " .. PREP_PRON[nx]); i = i + 1 else emit("a") end
					end
					i = i + 1
				elseif PREP[w] and nx and PREP_PRON[nx] and not (W(i + 2) and EN[W(i + 2)]) then
					if w == "with" and nx == "me" then emit("conmigo") elseif w == "with" and nx == "you" then emit("contigo")
					else emit(PREP[w] .. " " .. PREP_PRON[nx]) end
					i = i + 2
				elseif WH[w] then
					emit(question and WH[w] or (EW[w] or WH[w]:gsub("[áéíóú]", { ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u" })))
					i = i + 1
				else
					-- verb?
					local vf = EVF[w]
					local two = nx and EVF[w .. " " .. nx]
					local verbCtx = mode or subj or neg or (clauseStart and (not EN[w] or not nx or (nx and (OBJ[nx] or DET[nx] or PREP[nx] or ADV[nx] or nx == "to" or nx == "please" or nx == "now" or nx == "yet" or nx == "here" or nx == "there"))))
					if two and (verbCtx or not EN[w]) then
						local base, tag = two:match("^(.-)|(.)$")
						i = Verb(base, tag, i)
					elseif vf and (verbCtx or (not EN[w] and not EA[w] and not EW[w] and not PREP[w])) then
						local base, tag = vf:match("^(.-)|(.)$")
						i = Verb(base, tag, i)
					else
						local txt, g, pl, after = NP(i)
						if txt then
							emit(txt); i = after
							if not subj and isVerb(i) then subj = pl and 6 or 3 end
						elseif PREP[w] then emit(PREP[w]); i = i + 1
						elseif clauseNeg and NEG_WORD[w] then emit(NEG_WORD[w]); i = i + 1
						elseif EW[w] then
							emit(EW[w]); i = i + 1
							if w == "everyone" or w == "guys" or w == "please" or w == "ok" or w == "okay" or w == "hey" or w == "so" or w == "now" then
								keepStart = true; if w ~= "please" and w ~= "ok" and w ~= "okay" and w ~= "now" and w ~= "so" and w ~= "hey" then plCmd = true end
							end
						elseif EA[w] then emit(EA[w]); i = i + 1
						else emit(w); i = i + 1 end
					end
					if keepStart then keepStart = false; clauseStart = true else clauseStart = false end
				end
			end
		end
	end
	local r = " " .. table.concat(out, " ") .. " "
	r = r:gsub(" a el ", " al "):gsub(" de el ", " del "):gsub("  +", " ")
	r = r:gsub("^%s+", ""):gsub("%s+$", "")
	if question then
		r = r:gsub("[%?]+$", "")
		if not r:find("^\194\191") then r = "\194\191" .. r end
		r = r .. "?"
	end
	r = r:gsub("^(\194\191?)(%l)", function(a, b) return a .. b:upper() end)
	return r
end
