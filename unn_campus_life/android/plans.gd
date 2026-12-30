class_name Plans extends RefCounted
# Which rooms a building has, and who works there. Engineering is written out building by building, the others follow their faculty or department.
# ALL OF IT IS A GUESS from what such departments usually have: no floor plan or room list of UNN was used. Real rooms go in here as soon as somebody sends them.
# A room is [the words on its door, its kind]. Kinds are furnished in rooms.gd: fill(). The people are roles, never real persons.
const ENG := {
	B0489 = [[[["Machine Shop", "machine"], ["Tool Store", "store"], ["Technologists", "general"], ["Fitting Shop", "machine"]]], [[["Lecture Room 1", "class"], ["Lecture Room 2", "class"], ["Drawing Studio", "drawing"], ["Class Advisers", "office"], ["Lecture Room 3", "class"]]], [[["Welding and Fabrication", "weld"], ["Engine Laboratory", "engine"], ["Fluid Mechanics Laboratory", "fluid"], ["Laboratory Office", "office"]]]],
	B0544 = [[[["Head of Department", "hod"], ["General Office", "general"], ["Thermodynamics Laboratory", "engine"], ["CAD Room", "computer"], ["Staff Office 1", "office"], ["Staff Office 2", "office"], ["Seminar Room", "seminar"], ["Lecture Room", "class"], ["Staff Office 3", "office"], ["Toilet", "wc"]]]],
	B0543 = [[[["Concrete and Materials Laboratory", "concrete"], ["Soil Mechanics Laboratory", "soil"], ["Hydraulics Laboratory", "fluid"], ["Technologists", "general"], ["Toilet", "wc"]], [["Head of Department", "hod"], ["General Office", "general"], ["Lecture Room 1", "class"], ["Lecture Room 2", "class"], ["Staff Office 1", "office"], ["Staff Office 2", "office"], ["Seminar Room", "seminar"]], [["Drawing Studio", "drawing"], ["Computer Room", "computer"], ["Structures Laboratory", "concrete"], ["Staff Office 3", "office"], ["Staff Office 4", "office"], ["Lecture Room 3", "class"]]]],
	B0490 = [[[["Electrical Machines Laboratory", "power"], ["Power Systems Laboratory", "power"], ["Lecture Room", "class"], ["Head of Department", "hod"], ["General Office", "general"], ["Measurements Laboratory", "electronics"], ["Staff Office 1", "office"]]]],
	B0431 = [[[["Electronics Laboratory", "electronics"], ["General Office", "general"], ["Lecture Room 1", "class"], ["Toilet", "wc"]], [["Head of Department", "hod"], ["Communications Laboratory", "electronics"], ["Computer Room", "computer"], ["Staff Office 1", "office"], ["Staff Office 2", "office"]]]],
	B0438 = [[[["Instrumentation Laboratory", "electronics"], ["General Office", "general"], ["Lecture Room 1", "class"]], [["Head of Department", "hod"], ["Biomedical Laboratory", "biomed"], ["Staff Office 1", "office"], ["Computer Room", "computer"]], [["Lecture Room 2", "class"], ["Biomechanics Laboratory", "biomed"], ["Staff Office 2", "office"]]]],
	B0439 = [[[["Materials Laboratory", "concrete"], ["Fluids Laboratory", "fluid"], ["Laboratory Office", "office"]], [["Electronics Laboratory", "electronics"], ["Computer Room", "computer"], ["Seminar Room", "seminar"]]]]}
# faculty or department words -> what fills its floors. The first list is the ground floor, the last one is used again for higher floors.
const LIKE := [
	[["pharm"], [[["Pharmacy Practice Laboratory", "lab"], ["Lecture Room", "class"], ["General Office", "general"], ["Dispensary Teaching Room", "store"]], [["Pharmaceutical Chemistry Laboratory", "lab"], ["Staff Office", "office"], ["Lecture Room", "class"], ["Pharmacology Laboratory", "lab"]]]],
	[["zoology", "biological", "jimbaz"], [[["Biology Laboratory", "lab"], ["Lecture Room", "class"], ["General Office", "general"], ["Specimen Room", "store"]], [["Microbiology Laboratory", "lab"], ["Staff Office", "office"], ["Head of Department", "hod"], ["Lecture Room", "class"]]]],
	[["vet"], [[["Animal Clinic", "ward"], ["Laboratory", "lab"], ["Lecture Room", "class"], ["Head of Department", "hod"], ["Staff Office", "office"]]]],
	[["library science"], [[["Cataloguing Room", "read"], ["Lecture Room", "class"], ["Head of Department", "hod"]], [["Computer Room", "computer"], ["Staff Office", "office"], ["Lecture Room", "class"]]]],
	[["arts complex"], [[["Lecture Room", "class"], ["Lecture Room", "class"], ["General Office", "general"], ["Studio", "drawing"]], [["Head of Department", "hod"], ["Staff Office", "office"], ["Staff Office", "office"], ["Seminar Room", "seminar"], ["Lecture Room", "class"]]]],
	[["vte"], [[["Teaching Workshop", "machine"], ["Lecture Room", "class"], ["Typing Room", "computer"]], [["Head of Department", "hod"], ["Staff Office", "office"], ["Lecture Room", "class"]]]],
	[["education", "social", "economics", "political", "public administration", "general studies", "post graduate", "cec", "adf"], [[["General Office", "general"], ["Lecture Room", "class"], ["Lecture Room", "class"], ["Toilet", "wc"]], [["Head of Department", "hod"], ["Staff Office", "office"], ["Staff Office", "office"], ["Lecture Room", "class"], ["Seminar Room", "seminar"], ["Computer Room", "computer"]]]],
	[["primary school"], [[["Primary 1", "class"], ["Primary 2", "class"], ["Head Teacher", "hod"], ["Primary 3", "class"]], [["Primary 4", "class"], ["Primary 5", "class"], ["Staff Room", "general"]]]],
	[["administration building"], [[["Enquiries", "general"], ["Records", "store"], ["Office", "office"], ["Board Room", "seminar"]], [["Office", "office"], ["Office", "office"], ["Conference Room", "seminar"], ["Secretary", "general"]]]],
	[["african studies"], [[["Reading Room", "read"], ["Exhibition Room", "store"], ["General Office", "general"]], [["Research Office", "office"], ["Seminar Room", "seminar"], ["Lecture Room", "class"]]]],
	[["doctor"], [[["Waiting Room", "general"], ["Consulting Room", "clinic"], ["Consulting Room", "clinic"], ["Treatment Room", "ward"]]]],
	[["post office"], [[["Counter", "general"], ["Sorting Room", "store"], ["Office", "office"]]]],
	[["works"], [[["Workshop", "machine"], ["Store", "store"], ["Office", "office"]], [["Office", "office"], ["Drawing Office", "drawing"], ["Store", "store"]]]],
	[["carpentry"], [[["Carpentry Workshop", "machine"], ["Timber Store", "store"], ["Office", "office"]]]],
	[["electrical unit"], [[["Electrical Workshop", "power"], ["Store", "store"], ["Office", "office"]]]],
	[["lion water"], [[["Bottling Room", "fluid"], ["Store", "store"], ["Office", "office"]]]],
	[["abuja"], [[["Lecture Room", "class"], ["Lecture Room", "class"], ["Class Advisers", "office"], ["Toilet", "wc"]], [["Lecture Room", "class"], ["Staff Office", "office"], ["Lecture Room", "class"], ["Seminar Room", "seminar"], ["Computer Room", "computer"]]]]]
const WIDE := {"class": 8.4, "office": 4.2, "hod": 5.2, "general": 6., "computer": 9., "machine": 13., "weld": 9., "engine": 10., "fluid": 11., "concrete": 11., "soil": 9., "power": 11., "electronics": 9.5, "biomed": 9., "drawing": 9.5, "lab": 10., "seminar": 7., "wc": 3.4, "store": 4.4, "clinic": 4.6, "ward": 7., "read": 9., "hostel": 3.7}

static func knows(b: Dictionary) -> bool: return ENG.has(b.id) or not like(b).is_empty()
static func like(b: Dictionary) -> Array:
	var n: String = b.n.to_lower(); if n == "": return []
	for q in LIKE: for w in q[0]: if w in n: return q[1]
	return []
static func rooms(b: Dictionary, part: int, n: int) -> Array: # a fresh list for one floor. part: buildings with several entrances are written wing by wing
	var l: Array = []
	var q: Array = ENG[b.id][mini(part, ENG[b.id].size() - 1)] if ENG.has(b.id) else like(b)
	if not q.is_empty() and (n < q.size() or not ENG.has(b.id)): l = q[mini(n, q.size() - 1)]
	return l.duplicate(true)

# who is found in which kind of room, and what they say to somebody who comes in
const WHO := {"class": "Lecturer", "hod": "Secretary", "general": "Office staff", "office": "Lecturer", "machine": "Technologist", "weld": "Welder", "engine": "Technologist", "fluid": "Technologist", "concrete": "Technologist", "soil": "Technologist", "power": "Technologist", "electronics": "Technologist", "biomed": "Technologist", "drawing": "Tutor", "lab": "Laboratory attendant", "computer": "Computer room attendant", "library": "Librarian", "read": "Librarian", "clinic": "Nurse", "ward": "Nurse", "store": "Store keeper", "bank": "Cashier", "shop": "Shop keeper", "food": "Cook", "seminar": "Tutor"}
const SAY := {
	"class": ["You are just in time. Please find a seat.", "Today we solve the problems from last week.", "Please write your name on the attendance sheet."], "hod": ["Good day. Do you have an appointment?", "The Head of Department will see you soon."], "general": ["Good day. Please drop your form in the tray.", "Course forms are signed here."], "office": ["Good day. Is it about your project?", "Come in, sit down."],
	"machine": ["Safety boots first, then the machine.", "This lathe is for shafts. Watch your sleeves.", "Never leave the key in the chuck."], "weld": ["Do not look at the arc without a mask.", "Mind the gas hoses."], "engine": ["We test how much power this engine gives.", "Read the temperature before you start it."], "fluid": ["Open the valve slowly and watch the flow.", "The pump must be full of water before it starts."],
	"concrete": ["We crush the cubes after 28 days.", "Weigh the sand and the cement first."], "soil": ["Shake the sieves for ten minutes.", "Dry the soil before you weigh it."], "power": ["Check that the supply is off first.", "Read the voltage and the current together."], "electronics": ["Set the scope, then connect the probe.", "Mind the soldering iron, it is hot."], "biomed": ["This monitor reads the heart beat.", "Clean your hands before the test."],
	"drawing": ["Sharpen your pencil. Clean lines only.", "First angle projection today."], "lab": ["Lab coats on, please.", "Rinse the glassware when you finish."], "computer": ["Please log out when you finish.", "No food near the computers."], "library": ["Quiet, please.", "Books are due back in two weeks."], "read": ["Quiet, please."], "clinic": ["Please sit, the doctor will call you."], "ward": ["Please keep your voice low."], "store": ["Sign for whatever you take."], "bank": ["Next customer, please."], "shop": ["Welcome! What do you need?"], "food": ["Welcome! The rice is hot."], "seminar": ["We start with your presentation."]}
