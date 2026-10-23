-- Engine.lua
-- Xal's Welcome Wagon - startup and saved variables.

local addonName, addonTable = ...
local Engine = addonTable.Engine

-- {name} is swapped for the member's name when the message is sent.
Engine.DEFAULTS = {
    welcomeNew     = true,
    whisperNew     = false,
    whisperMessage = "Welcome to the guild, {name}! Glad to have you - ask if you need anything.",
    welcomeBack    = true,
    delay          = 3,   -- seconds to wait before posting
    bufferMinutes  = 30,  -- no repeat welcome-back for the same member inside this window
    inviteMenu     = true,
    soundNew       = false, -- play a sound when a new-member welcome is waiting
    soundBack      = false, -- play a sound when a welcome-back is waiting
    soundGrats     = false, -- play a sound when a congratulation is waiting
    soundChoiceNew   = "readycheck", -- each alert has its own sound; keys into Prompt.SOUNDS
    soundChoiceBack  = "toast",
    soundChoiceGrats = "questlist",
    iconScaleNew   = 100,   -- alert icon size per kind of alert, percent
    iconScaleBack  = 100,
    iconScaleGrats = 100,
    gratsOn        = false, -- congratulate guildmates' achievements (off by default)
    gratsMinPoints = 0,     -- ignore achievements worth fewer points than this (0 = congratulate all)
}

-- Built-in lines that ship with the addon. Players can add their own on top
-- (MessageEditor.lua); the greeter picks at random from built-in + custom,
-- never the same line twice in a row. {name} is swapped for the member's name.
Engine.WELCOME_NEW_MESSAGES = {
    "Everyone say hi to {name}, our newest member!",
    "A new adventurer approaches! Glad you're here, {name}.",
    "Pull up a chair, {name} - you're one of us now.",
    "{name} just joined the party. Make some noise, everyone!",
    "Fresh recruit on deck! Great to have you, {name}.",
    "Look what the portal dragged in - hey there, {name}!",
    "{name} has entered the hall. Grab a mug, the first round's on us!",
    "Happy to have you aboard, {name}! Holler if you need anything.",
    "The roster just got better - hi, {name}!",
    "{name}, you made it! Make yourself at home.",
    "New face alert! Say hello to {name}, everybody.",
    "Hey {name}, glad you found us. Don't be a stranger in chat!",
    "Ding! {name} has joined the guild. Grats on the best decision today.",
    "{name} has arrived - roll out the red carpet!",
    "Welcome to the family, {name}!",
    "Achievement unlocked: {name} joined the best guild around!",
    "Hearthstone set! {name} calls this guild home now.",
    "Raise your tankards - {name} has joined our ranks!",
    "A wild {name} appeared! Everyone say hi.",
    "{name} just signed the guild charter. No take-backs!",
    "Hey {name}! Questions, runs, or just chatting - we've got you.",
    "Another hero joins the cause. Good to have you, {name}!",
    "{name} is officially one of us. Go easy on the repair bills!",
    "Loot just got a little more competitive - hi there, {name}!",
    "Roll call! Give {name} a warm hello, everyone.",
    "Grab a seat by the hearth, {name} - you're family now.",
    "{name} has joined the adventure. Let the shenanigans begin!",
    "Big hello to {name}, our latest recruit!",
    "Ready the welcome banners - {name} is here!",
    "{name} just leveled up their guild life. Glad you're with us!",
    "Somebody fetch {name} a tabard - they're one of us now!",
    "Our numbers grow stronger. Hi, {name}!",
    "{name} has answered the call. Great to have you!",
    "Shout out to {name} for joining the crew!",
    "A new name on the roster - hey there, {name}!",
    "{name}, consider this your official guild hug.",
    "The party's complete - {name} just arrived!",
    "Fresh blood! Er, fresh friend. Hi, {name}!",
    "{name} has joined! Quick, everyone act normal.",
    "Good news, everyone - {name} is now part of the guild!",
    "{name} just made the guild a little more awesome.",
    "Ahoy, {name}! Glad to have you on deck.",
    "Let's hear it for {name}, the newest member of the guild!",
    "Hey {name}, ask anything anytime - we're happy to help.",
    "{name} rolled Need on our guild and won. Congrats!",
    "Make way for {name}! Glad you found your way here.",
    "A new champion joins our ranks - hi, {name}!",
    "{name} is in the house! Say hello, everyone.",
    "Settle in, {name} - it's good to have you.",
    "{name} just joined. Someone show them where the snacks are!",
    "Another friendly face! Hi, {name}!",
    "{name} has entered the guild. Adventure awaits!",
    "Hello and hooray for {name}!",
    "Light the lanterns - {name} has arrived!",
    "{name}, you picked a great crew. Glad you're here!",
    "Hey everyone, give {name} a big wave!",
    "{name} has been recruited! Excellent choice, if we say so ourselves.",
    "Glad to have you, {name}! Jump into chat anytime.",
    "{name} has joined our merry band!",
    "The guild just got one hero stronger - hi, {name}!",
    "{name}, your seat at the table is ready.",
    "Greetings, {name}! May your loot be plentiful.",
    "Raise a glass for {name}, our newest guildie!",
    "Hey {name}! Glad our paths crossed.",
    "{name} has joined - may your keys be timed and your drops be epic!",
    "Hi {name}! Don't hesitate to ask for help or a group.",
    "Behold! {name} has joined the guild.",
    "{name} is now part of the story. Glad you're here!",
    "Look alive, folks - {name} just joined!",
    "Happy to see you here, {name}! Settle right in.",
    "{name} found the best guild on the realm. Smart move!",
    "The welcome wagon rolls out for {name}!",
    "Hey {name}, welcome aboard the ship!",
    "Glad you joined us, {name}! We're a friendly bunch, promise.",
    "A toast to {name}, our newest adventurer!",
    "{name} has joined! Your first quest: say hi in chat.",
    "Delighted to have you, {name}!",
    "{name} is officially guild material. Glad you're here!",
    "Hey hey, {name}! You're gonna fit right in.",
    "Everyone, meet {name}! Be nice, they're new.",
    "{name} has joined the ranks. Onward to glory!",
    "Just in: {name} is our newest member!",
    "Nice to meet you, {name}! Glad you're part of the guild.",
    "{name}, the guild hall doors are open for you.",
    "Huzzah! {name} has joined us!",
    "Say hello to {name}, our newest friend in Azeroth!",
    "{name} joined the guild - the stars have aligned!",
    "Happy trails start here, {name}. Glad to have you!",
    "Can I get a cheer for {name}?",
    "{name} just joined. The adventure gets better from here!",
    "Great to have you, {name}! Make yourself comfortable.",
    "Here's to many runs together, {name}!",
    "{name} has taken the oath. Welcome to the clan!",
    "Our newest legend in the making: {name}!",
    "{name} has joined - let's give them a proper hello!",
    "Hiya {name}! So glad you're here.",
    "{name}, glad you chose us! Let's go make some memories.",
    "New member alert: {name}! Say hi, everyone.",
    "{name} is here! The guild feels more complete already.",
    "Hey {name}, grab your gear - adventure's calling!",
}

Engine.WELCOME_BACK_MESSAGES = {
    "Welcome back, {name}!",
    "Hey {name}, good to see you!",
    "{name} has returned! Welcome back!",
    "Look who's back - hey {name}!",
    "Welcome back, {name}! The guild missed you.",
    "{name}! Glad you made it back.",
    "Hey hey, {name} is here! Welcome back!",
    "Good to have you back, {name}!",
    "Welcome back to Azeroth, {name}!",
    "{name} is back in action - welcome!",
    "Oh hey, {name}! Welcome back!",
    "The legend returns - welcome back, {name}!",
    "Welcome back, {name}! Ready for some adventures?",
    "{name}! Pull up a chair, welcome back.",
    "There they are! Welcome back, {name}!",
    "Hiya {name}, welcome back!",
    "Welcome back, {name} - hope your day's going well!",
    "{name} has logged in. Welcome back, friend!",
    "Look who's back! Hey {name}!",
    "{name} has returned to Azeroth. Good to see you!",
    "Hey {name}, missed you around here!",
    "The hero returns! Hi, {name}!",
    "{name} is back online - let the fun resume!",
    "Hey {name}! Ready for another round?",
    "{name} has logged in. The guild is complete again!",
    "Good to see you again, {name}!",
    "There's {name}! Hope you're doing well.",
    "{name} is back! Grab a seat.",
    "Welcome home, {name}!",
    "Hey {name}, the guild hall missed you!",
    "{name} just logged on - say hi, everyone!",
    "Back for more, {name}? Love to see it!",
    "{name} has re-entered the world. Hello!",
    "Ah, {name} returns! Good timing.",
    "Hey there, {name}! Glad you're back.",
    "{name} is online! Adventure awaits.",
    "Look alive, folks - {name} is back!",
    "{name}! Just in time.",
    "Hey {name}, how's it going?",
    "Good to have you back online, {name}!",
    "{name} has joined the fray once more!",
    "Hello again, {name}!",
    "{name} logs in, and the day gets better.",
    "Hey {name}! Hope the queue was kind to you.",
    "The legend {name} is back in action!",
    "{name} has arrived. Let's have some fun!",
    "Yo {name}! Welcome back.",
    "Hey {name}, ready to make some gold?",
    "{name} has hearthed back home to us!",
    "Happy to see you, {name}!",
    "{name} is back! Anyone need a group?",
    "Greetings, {name}! Good to see you online.",
    "Hey {name}, the adventure continues!",
    "{name} has returned! Did you bring snacks?",
    "Hi {name}! Glad you could make it.",
    "{name} is back from the real world. Welcome!",
    "Ahoy, {name}! Back on deck.",
    "Hey hey, {name} is back!",
    "{name} logged in. Everyone act casual!",
    "Back again, {name}? We knew you couldn't stay away.",
    "Hey {name}! Hope your day's been a good one.",
    "{name} is here! Party's officially started.",
    "Look what the hearthstone brought back - hi, {name}!",
    "Hey {name}, good to have you with us again!",
    "{name} returns, stronger than ever!",
    "Hello, {name}! Welcome back to the madness.",
    "{name} just popped in. Hi there!",
    "Nice to see you, {name}!",
    "{name} is back online. Let's go!",
    "Hey {name}! The guild says hi.",
    "Oh look, it's {name}! Welcome back.",
    "{name} has resumed their adventure. Hello!",
    "Good to see your name light up, {name}!",
    "Hey {name}, the gang's all here now!",
    "{name}! Long time no see. Welcome back!",
    "{name} is back - may your loot rolls be lucky today!",
    "Hey {name}, ready to conquer the day?",
    "{name} has logged back in. Cheers!",
    "Back in the saddle, {name}? Hello!",
    "Hey {name}, glad you're here again!",
    "{name} is online! Good vibes incoming.",
    "Hello there, {name}! Welcome back.",
    "{name} has arrived - just in time for the fun.",
    "Hey {name}! Pull up a chair.",
    "{name} rejoins the world. Hi!",
    "Welcome back, {name} - the guild's brighter with you on.",
    "Hey {name}, hope you're ready for some adventures!",
    "{name} is back! Let's make it a good session.",
    "Good evening, good morning, or good whenever, {name}!",
    "{name} has entered the chat. Hello!",
    "Hey {name}! We saved you a seat.",
    "{name} is back in Azeroth. Hello, friend!",
    "Hi {name}! Good to see you again.",
    "{name} has logged in. Let the adventure continue!",
    "Hey {name}, welcome back to the crew!",
    "{name}! There you are.",
    "Glad you're back, {name}!",
    "{name} is here - let's make some memories!",
    "Hey {name}, back for another adventure?",
    "Hello {name}! Good to have you online again.",
}

-- Congratulations for a guildmate's achievement. Same rules as the welcomes:
-- random, never the same line twice in a row, and players can add their own.
-- {name} is the guildmate, {achievement} is the achievement's name.
Engine.GRATS_MESSAGES = {
    "Grats, {name}!",
    "Congrats on {achievement}, {name}!",
    "Nice one, {name} - {achievement}!",
    "{name} got {achievement}! Well done!",
    "Look at {name} go! Congrats on {achievement}!",
    "Gratz {name}! {achievement} is a good one.",
    "Way to go, {name}!",
    "{achievement}! Congrats, {name}!",
    "Well earned, {name}! Congrats on {achievement}.",
    "Grats on {achievement}, {name} - nicely done!",
    "Another one for {name}! Congrats on {achievement}!",
    "Big grats to {name} for {achievement}!",
    "{name} strikes again! {achievement}, nice!",
    "Hats off to {name} for {achievement}!",
    "Congratulations, {name}! {achievement} - that's no small thing.",
    "Nicely done, {name}!",
    "{name}, you absolute legend - {achievement}!",
    "Proud of you, {name}! Congrats on {achievement}.",
    "Grats {name}! Keep them coming!",
    "{achievement} is yours, {name}! Congrats!",
    "Well played, {name}! Grats on {achievement}.",
    "Another achievement for {name} - grats!",
    "Grats on the {achievement}, {name}!",
    "Impressive, {name}! Congrats on {achievement}.",
    "{name} just picked up {achievement}. Grats!",
    "Way to get {achievement}, {name}!",
    "That's how it's done, {name}! Congrats!",
    "Congrats {name}, you earned it!",
    "A round of applause for {name} and {achievement}!",
    "Gratz on {achievement}, {name}!",
    "Nice work on {achievement}, {name}!",
    "{name} makes it look easy. Grats on {achievement}!",
    "Look who just got {achievement} - grats, {name}!",
    "Thumbs up for {name}! {achievement}, well done!",
    "Congrats to {name} on a great one - {achievement}!",
    "Grats, {name}! The guild is proud.",
    "{name} added {achievement} to the collection. Congrats!",
    "Woo! {achievement}! Grats, {name}!",
    "Super job, {name}! Congrats on {achievement}.",
    "Another win for {name}! Grats on {achievement}.",
    "Grats {name}, that's a good one!",
    "You did it, {name}! {achievement}!",
    "Congratulations on {achievement}, {name} - well deserved!",
    "Cheers to {name} for {achievement}!",
    "That's a nice one, {name} - grats on {achievement}!",
    "Fantastic, {name}! Congrats on {achievement}.",
    "{name} is on a roll! Grats on {achievement}!",
    "Good stuff, {name}! {achievement} is done!",
    "Gratz {name}, you're making the guild look good!",
    "Grats on {achievement}, {name}. Well played!",
    "Well done, {name}! {achievement}, nice work!",
    "A shiny new achievement for {name}! Grats on {achievement}!",
    "Congrats {name}! {achievement} suits you.",
    "Not bad at all, {name}! Grats on {achievement}.",
    "Grats {name}, keep up the great work!",
    "{name} did the thing! Congrats on {achievement}!",
    "Kudos to {name} on {achievement}!",
    "Awesome, {name}! Grats on {achievement}.",
    "Another one down, {name}! {achievement} - grats!",
    "Nicely earned, {name}! Congrats!",
    "Grats on {achievement}, {name} - you make it look easy!",
    "{name} gets {achievement}! Well deserved!",
    "We love to see it - grats, {name}!",
    "Great job on {achievement}, {name}!",
    "Congrats, {name}! That one takes some doing.",
    "Gratz {name}! {achievement} done and dusted.",
    "Applause for {name}! {achievement}!",
    "{name}, that's {achievement} in the bag. Grats!",
    "Well, well, {name} - {achievement}! Congrats!",
    "{achievement} for {name}! Let's go!",
    "Gratz {name}, you've earned a drink for {achievement}!",
    "Excellent work on {achievement}, {name}!",
    "Go {name}! Congrats on {achievement}!",
    "Hey {name}, congrats on {achievement}!",
    "Congrats {name} - the guild salutes you!",
    "{name} unlocked {achievement}! Grats!",
    "Great one, {name}! Congrats on {achievement}.",
    "So proud of you, {name} - grats on {achievement}!",
    "Grats {name}! On to the next one.",
    "Beautiful, {name}! {achievement} - congrats!",
    "{name} wins again! Congrats on {achievement}.",
    "Bravo, {name}! {achievement}!",
    "Congrats on a job well done, {name}!",
    "Way to go on {achievement}, {name}! Grats!",
    "{name}, that's a great pickup - {achievement}. Grats!",
    "Yes! {achievement}! Grats, {name}!",
    "Grats {name} - another feather in your cap!",
    "Take a bow, {name}! Congrats on {achievement}.",
    "Wonderful, {name}! Congrats on {achievement}.",
    "Grats to {name} on a fine {achievement}!",
    "{name} sealed the deal on {achievement}. Congrats!",
    "You've done it again, {name}! Grats!",
    "Hooray for {name}! {achievement}!",
    "Congrats, {name}! Enjoy {achievement}.",
    "Another milestone for {name} - congrats on {achievement}!",
    "Gratz {name}, great stuff on {achievement}!",
    "Nicely handled, {name}! Congrats on {achievement}.",
    "Grats {name}! {achievement} looks good on you.",
    "Cheers, {name}! Congrats on {achievement}!",
    "A hearty grats to {name} for {achievement}!",
}

local function EnsureDB()
    if type(XalsWelcomeWagonDB) ~= "table" then XalsWelcomeWagonDB = {} end
    local db = XalsWelcomeWagonDB
    for k, v in pairs(Engine.DEFAULTS) do
        if db[k] == nil then db[k] = v end
    end
    -- Last time each member was greeted (key = "Name-Realm", value = time()).
    if type(db.lastGreeted) ~= "table" then db.lastGreeted = {} end
    -- Player-added lines, mixed in with the built-ins.
    if type(db.customJoin) ~= "table" then db.customJoin = {} end
    if type(db.customBack) ~= "table" then db.customBack = {} end
    if type(db.customGrats) ~= "table" then db.customGrats = {} end
    -- Earlier test builds used one custom line per kind - carry a changed
    -- join line over into the new list, then drop the old fields.
    if type(db.newMessage) == "string" and db.newMessage ~= "Welcome to the guild, {name}!" then
        table.insert(db.customJoin, db.newMessage)
    end
    db.newMessage = nil
    db.backMessage = nil
end

function Engine:GetDB()
    EnsureDB()
    return XalsWelcomeWagonDB
end

-- Message lists. kind = "join", "back" or "grats".
function Engine:GetBuiltinList(kind)
    if kind == "back" then return Engine.WELCOME_BACK_MESSAGES end
    if kind == "grats" then return Engine.GRATS_MESSAGES end
    return Engine.WELCOME_NEW_MESSAGES
end

function Engine:GetCustomList(kind)
    local db = Engine:GetDB()
    if kind == "back" then return db.customBack end
    if kind == "grats" then return db.customGrats end
    return db.customJoin
end

function Engine:AddCustom(kind, text)
    table.insert(Engine:GetCustomList(kind), text)
end

function Engine:RemoveCustom(kind, index)
    table.remove(Engine:GetCustomList(kind), index)
end

function Engine:Init()
    EnsureDB()

    addonTable.Greeter:Init()
    addonTable.InviteMenu:Init()
    addonTable.SettingsPanel:Init()
    addonTable.MinimapButton:Register()

    addonTable.WhatsNew:CheckAndShow()
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
    Engine:Init()
end)
