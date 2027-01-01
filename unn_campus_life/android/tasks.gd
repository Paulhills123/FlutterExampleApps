class_name Tasks extends RefCounted
# Everything the student can do: the tasks of each level, the questions, the food, the races. The rules are in study.gd.
# ALL OF IT IS MADE UP for the game: no real timetable, price, course list or staff of UNN was used.
# A step is: ride (get into a vehicle), at (reach a place), room (find a kind of room in a building, then do something), eat, sleep.
# door: which front door of a long building, 0 to 2. limit: the time for a timed walk, times the usual time.
const LEVELS := [
	{name = "100 Level", tasks = [
		{id = "a1", name = "Registration", say = "Find a vehicle, go to the administration building and register.", pay = 1500, steps = [{t = "ride", type = ""}, {t = "room", b = "B0860", kind = "general", do = "Register", say = "You are registered. Welcome, Lion!"}]},
		{id = "a2", name = "First lecture", say = "Be in a lecture room of General Studies before the time is up.", pay = 1500, steps = [{t = "room", b = "B0851", kind = "class", do = "Attend", quiz = "unn", limit = 1.}]},
		{id = "a3", name = "Eat something", say = "Students get hungry. Buy food in a restaurant, a shop or at a stall.", pay = 500, steps = [{t = "eat"}]},
		{id = "a4", name = "Library card", say = "Get your card in the Nnamdi Azikiwe Library.", pay = 1000, steps = [{t = "room", b = "B0713", kind = "library", do = "Get card", say = "You have a library card now."}]}]},
	{name = "200 Level", tasks = [
		{id = "b1", name = "Mathematics lecture", say = "Lecture in Mechanical Engineering. Do not be late.", pay = 2000, steps = [{t = "room", b = "B0544", kind = "class", do = "Attend", quiz = "maths", limit = 1.}]},
		{id = "b2", name = "Workshop practice", say = "Turn a shaft on the lathe in the Machine Shop.", pay = 2500, steps = [{t = "room", b = "B0489", door = 0, kind = "machine", do = "Use lathe", work = "Turning a shaft"}]},
		{id = "b3", name = "Technical drawing", say = "Find the Drawing Studio in the building behind Mechanical Engineering.", pay = 2000, steps = [{t = "room", b = "B0489", kind = "drawing", do = "Draw", quiz = "drawing"}]},
		{id = "b4", name = "First job", say = "Carry one passenger with a keke. Start it under Work.", pay = 1000, count = "keke", n = 1}]},
	{name = "300 Level", tasks = [
		{id = "c1", name = "Engine test", say = "Run the engine test in the Thermodynamics Laboratory.", pay = 3000, steps = [{t = "room", b = "B0544", kind = "engine", do = "Test engine", work = "Engine test"}]},
		{id = "c2", name = "Thermodynamics lecture", say = "Lecture in Mechanical Engineering. Do not be late.", pay = 2500, steps = [{t = "room", b = "B0544", kind = "class", do = "Attend", quiz = "thermo", limit = 1.}]},
		{id = "c3", name = "Flow of water", say = "Measure the flow in the Hydraulics Laboratory of Civil Engineering.", pay = 3000, steps = [{t = "room", b = "B0543", kind = "fluid", do = "Open valve", work = "Setting the flow"}, {t = "room", b = "B0543", kind = "fluid", do = "Report", quiz = "fluid"}]},
		{id = "c4", name = "Campus runner", say = "Finish the bicycle race.", pay = 2000, count = "race_bike", n = 1},
		{id = "c5", name = "Delivery", say = "Deliver two parcels. Start them under Work.", pay = 2000, count = "parcel", n = 2}]},
	{name = "400 Level", tasks = [
		{id = "d1", name = "Welding", say = "Weld a frame in the Welding and Fabrication shop.", pay = 4000, steps = [{t = "room", b = "B0489", door = 2, kind = "weld", do = "Weld", work = "Welding a frame"}]},
		{id = "d2", name = "Strength of materials", say = "Lecture in Civil Engineering. Do not be late.", pay = 3000, steps = [{t = "room", b = "B0543", kind = "class", do = "Attend", quiz = "strength", limit = 1.}]},
		{id = "d3", name = "Industrial training", say = "Work a day in the workshop of the Works Department.", pay = 6000, steps = [{t = "room", b = "B0784", kind = "machine", do = "Start work", work = "Repairing a pump"}]},
		{id = "d4", name = "Power laboratory", say = "Start the motor in Electrical Engineering.", pay = 3000, steps = [{t = "room", b = "B0490", kind = "power", do = "Start motor", work = "Starting the motor"}]},
		{id = "d5", name = "Pay your way", say = "Earn 10,000 naira in all with work.", pay = 3000, count = "earned", n = 10000}]},
	{name = "500 Level", tasks = [
		{id = "e1", name = "Project research", say = "Read for your project in the library.", pay = 3000, steps = [{t = "room", b = "B0713", kind = "library", do = "Read", quiz = "research"}]},
		{id = "e2", name = "Test the material", say = "Crush the concrete cubes in Civil Engineering.", pay = 4000, steps = [{t = "room", b = "B0543", kind = "concrete", do = "Crush cube", work = "Cube test"}]},
		{id = "e3", name = "Campus driver", say = "Finish the car race.", pay = 3000, count = "race_sedan", n = 1},
		{id = "e4", name = "Project defence", say = "Defend your project in the seminar room of Mechanical Engineering.", pay = 6000, steps = [{t = "room", b = "B0544", kind = "seminar", do = "Defend", quiz = "defence", limit = 1.}]},
		{id = "e5", name = "Graduation", say = "Go to Princess Alexandra Auditorium. Bring your smile.", pay = 20000, after = 4, steps = [{t = "room", b = "B0809", kind = "theatre", do = "Graduate", say = "Congratulations, graduate!"}]}]}]
# id, name, vehicle ("" on foot), the places the way goes through, seconds for gold, silver and bronze for each 100 metres
const RACES := [
	["race_foot", "Campus run", "", ["Library", "General Studies", "Arts"], [22., 27., 40.]],
	["race_bike", "Bicycle race", "bike", ["Library", "Pharmacy", "Abuja building", "Biomedical Engineering"], [16., 21., 34.]],
	["race_sedan", "Car race", "sedan", ["Main Gate", "Library", "Stadium", "2nd Gate"], [10., 14., 24.]]]
# name, price, how much energy it gives
const FOOD := [["Okpa", 500, .35], ["Moi moi", 600, .3], ["Abacha", 1000, .45], ["Rice and stew", 1500, .7], ["Jollof rice and chicken", 2500, 1.]]
const SNACKS := [["Pure water", 50, .06], ["Biscuits", 300, .18], ["Bread and egg", 800, .45], ["Meat pie and drink", 1200, .6]]
const STALL := [["Pure water", 50, .06], ["Okpa", 500, .35], ["Roasted corn", 400, .28], ["Fried yam", 700, .42]]

# question, the right answer first, then wrong ones
const ASK := {
	"unn": [
		["What does UNN stand for?", "University of Nigeria, Nsukka", "Union of Northern Nigeria", "University of New Nsukka"],
		["What is the motto of the university?", "To restore the dignity of man", "Knowledge is power", "Unity and faith"],
		["In which state is Nsukka?", "Enugu", "Anambra", "Benue"],
		["In which year did the university open?", "1960", "1948", "1975"],
		["What are UNN students proudly called?", "Lions and Lionesses", "Eagles", "Tigers"],
		["Whose name does the main library carry?", "Nnamdi Azikiwe", "Obafemi Awolowo", "Ahmadu Bello"]],
	"maths": [
		["What is the derivative of x squared?", "2x", "x", "x cubed over 3"],
		["What is the integral of 2x?", "x squared + C", "2 + C", "x + C"],
		["What is the sine of 90 degrees?", "1", "0", "0.5"],
		["Solve 3x + 6 = 21.", "x = 5", "x = 9", "x = 7"],
		["Which matrix has an inverse?", "One with a determinant that is not 0", "One with determinant 0", "Any matrix with 2 rows"],
		["A right triangle has short sides 3 and 4. How long is the third?", "5", "6", "7"]],
	"drawing": [
		["Which line shows a hidden edge?", "Dashed line", "Thick full line", "Wavy line"],
		["Which line shows the middle of a hole?", "Chain line: long and short dashes", "Thick full line", "Dotted curve"],
		["What does a scale of 1:2 mean?", "The drawing is half the real size", "The drawing is twice the real size", "The drawing has 2 pages"],
		["In first angle projection, where does the plan (top view) go?", "Below the front view", "Above the front view", "On another sheet"],
		["What does the sign for diameter look like?", "A circle with a line through it", "A square", "A triangle"]],
	"thermo": [
		["The first law of thermodynamics is about...", "Energy is conserved", "Heat flows from cold to hot", "Pressure is constant"],
		["Which engine lights the fuel by compression?", "Diesel engine", "Petrol engine", "Steam engine"],
		["What is 27 degrees Celsius in kelvin, about?", "300 K", "246 K", "127 K"],
		["In which order does a four-stroke engine work?", "Intake, compression, power, exhaust", "Power, intake, exhaust, compression", "Exhaust, power, intake, compression"],
		["A process without heat going in or out is called...", "Adiabatic", "Isothermal", "Isobaric"],
		["Which machine has the highest possible efficiency between two temperatures?", "Carnot engine", "Diesel engine", "Gas turbine"]],
	"fluid": [
		["A pipe gets narrower. What does the water do there?", "It flows faster", "It flows slower", "It stops"],
		["What is the unit of pressure?", "Pascal", "Joule", "Watt"],
		["Which number tells if a flow is smooth or turbulent?", "Reynolds number", "Avogadro number", "Mach number"],
		["Pressure in still water depends on...", "Depth", "The shape of the tank", "The colour of the tank"],
		["What is the density of water, about?", "1000 kg per cubic metre", "100 kg per cubic metre", "10 kg per cubic metre"]],
	"strength": [
		["What is stress?", "Force divided by area", "Force times length", "Mass divided by volume"],
		["What is strain?", "Change in length divided by the first length", "Force divided by area", "Force times time"],
		["What does Young's modulus tell you?", "How stiff a material is", "How heavy it is", "How hot it can get"],
		["Which is best in compression but weak in tension?", "Plain concrete", "Steel", "Aluminium"],
		["Why do we put steel in concrete?", "To carry the tension", "To make it lighter", "To make it dry faster"],
		["A beam rests on two ends with a load in the middle. Where does it bend most?", "In the middle", "At the left end", "At the right end"]],
	"research": [
		["What must you do when you use somebody's words?", "Name the source", "Change one word", "Hide it"],
		["What comes first in a report?", "The abstract", "The references", "The appendix"],
		["Why do you repeat a measurement?", "To see how much it varies", "To use up time", "To get the answer you like"],
		["What is a hypothesis?", "An idea you can test", "A list of books", "The last page"]],
	"defence": [
		["Why does a machine part need a factor of safety?", "Loads and materials are never known exactly", "To make it cheaper", "To make it look strong"],
		["What do you do with a result that does not fit?", "Report it and look for the reason", "Leave it out", "Change it"],
		["Which steel is easiest to weld?", "Low carbon steel", "High carbon steel", "Cast iron"],
		["What does a bearing do?", "Carries a turning shaft with little friction", "Cools the engine", "Stores fuel"],
		["What limits every heat engine?", "Some heat must be given away", "The colour of the engine", "The size of the bolts"],
		["What does a heat treatment like quenching do to steel?", "Makes it harder", "Makes it transparent", "Makes it lighter"]]}
