# Fantasy Skylines Game Master Doc

Build a city you recognize from its skyline. Create the person who governs it, found a clan and live with the promises that made the city possible.

## The game we want to make

A river town has enough grain to feed everyone. The east bank still goes hungry because every cart shares a single crossing with the timber yards. Your sister offers to finance a second bridge if her guild gets the tolls. You can accept, redesign the freight roads or put a market beside the farms. Twenty years later, your heir may inherit a thriving waterfront and a very powerful aunt.

That is the core of Fantasy Skylines. Players should spend most of their time shaping streets, neighborhoods and services. The people they care about change which plans are possible, who benefits and what those plans cost over a lifetime.

## Design priorities in order

**City building comes first.** A player who spends an evening improving one town should have a complete game. Every essential infrastructure problem has a construction or policy solution accessible to any founder.

**People have agency.** Each governor has a home, relationships, a personal ambition and authority over actual spending. Give players time to know a small cast before adding more faces.

**A family leaves evidence.** A bridge can carry a patron’s name, a district can remember a broken promise and a rival can become the guardian of your heir. Keep those links through succession.

**The world gives cities context.** The regional map answers where supplies come from, who controls them and which town needs attention. Growing outward is optional.

## Working assumptions

Single-player PC game with pausable real time, a preindustrial fantasy setting and stylized 3D art. All names, tuning values and scope targets are proposals for preproduction. Engine and production budget remain open.

## Two maps and one calendar

Both views show the same settlements and people. Selecting a shortage anywhere should take the player straight to its cause.

### The world map

A relief map shows rivers, passes, political borders, clan seats and settlement models that grow as districts develop. Switch between food reserves, trade flows and political ties. Line thickness shows shipment volume. A broken route carries a warning symbol and an explanation.

Click a town once to see its governor, current ambition, population trend, cash balance, food reserves and latest visible change. Choose Visit to descend into its streets. For foreign towns show public construction and known leadership. Keep private finances and schemes hidden unless revealed.

### The city map

Pan, orbit and zoom from the whole valley to a market stall. Draw roads, mark street frontage for development, place civic buildings and inspect a household’s route to food or work. Select a governor’s portrait to locate their residence, office and sponsored projects.

Return to the world with the previous camera position and selection intact. Pin an urgent town to the screen while building elsewhere. Opening a city never advances time or resets queues.

### A rhythm for two timescales

**While building.** Pause freely to sketch alternatives. Confirm a plan to reserve funds and materials. Crews begin work when supplies arrive. Normal and fast speeds let players watch the result or skip quiet stretches.

**Each season.** Governments settle accounts and report exceptions. A single digest groups completed work and minor social news. Pause automatically for expiring commitments or a threatened succession, with configurable alerts.

**Across generations.** Start testing at four seasons of five minutes per year at normal speed. At fourfold speed, twenty quiet years take about 100 minutes. Test whether children grow up while players still remember their early choices.

## Building the city

The player controls the street plan and public works. Households and businesses decide where to settle within that plan.

### From empty land to a neighborhood

**Survey.** Show slope, flood exposure, fertile land and access to the nearest trade route before the first road. A riverside build saves hauling distance and puts homes on vulnerable ground.

**Connect.** Draw straight or curved roads with snapping and free placement. Preview cost, grade, displaced buildings and disconnected lots. Bridges snap to valid banks. Allow undo until construction starts.

**Allocate land.** Paint housing, shops or workshops along road frontage. Place farms on fertile plots and reserve public squares manually. Lots subdivide along the road. Show why each empty lot is waiting, such as missing water or weak demand for labor.

**Provide services.** Place wells, markets, granaries and clinics. Each serves a finite number of households along walkable routes. Shade streets by travel time and mark full facilities separately so players know when to add capacity.

**Watch it grow.** A supplied home with access to work and water adds residents. Sustained service and demand turn cottages into courtyard houses and then mixed-use blocks where density rules allow. Players may protect a historic street from redevelopment.

### Building should have consequences

A road widening preview lists the families and shops that would move. Offer relocation before demolition, show its cost and identify any named character affected. A displaced shopkeeper might later back a council petition. Ordinary maintenance stays routine.

### The test for a good building tool

Before committing, the player should know what the plan costs today, what it costs each season, who loses access during construction and which routes should improve. Afterward, compare actual travel times with the preview.

## How a city lives or fails

Start with food, timber, coin and available workers. Each shortage should leave visible clues on the street and an actionable explanation in the ledger.

### Follow a loaf of bread

Farms deliver grain to a granary. Market carts collect it and households walk to a stocked market. A farm needs workers and a passable road. A granary has a storage limit. A cart can only complete as many trips as the route allows.

Track production, stock, goods in transit and actual consumption separately. When a household misses a meal, show the first failed step and highlight the route. Expanding farmland helps a bad harvest. Sending more grain to a full depot wastes money.

### A worked balance test

Suppose 80 households each need one food unit per season. Farms produce 100 and a single crossing carries 12 carts with five units each. With no opening market stock, only 60 units reach town. The remaining 40 stay upstream if storage permits. The market is short by 20.

A freight bypass that frees four more trips closes the gap. A second crossing creates room for growth at a higher upkeep cost. Moving 20 households closer to a new farm-side market also works, provided they can still reach jobs. Let players discover all three through the same overlay.

### Money and recovery

Taxes, rents and tolls fund wages, maintenance, imports and construction. Each city has its own treasury. Record clan gifts and loans separately so a wealthy relative cannot silently drain another town.

When reserves fall, slow migration first. Persistent hunger leads to departures and vacant lots. Offer emergency imports, temporary rationing and a public works pause before collapse. Keep abandoned streets usable so a returning population can rebuild.

### A useful city report

Show food delivered against need, unfilled jobs, households without water, treasury change and the worst travel delay. Each number opens the affected places. Avoid a single score that hides the cause.

## Creating the founder

The opening should give players a person they recognize, a relationship they chose and a reason to care about their first street.

### Creation flow

**Choose an identity.** Set name, pronouns, adult age, face, skin tone, hair, build, voice style and attire. Preview the same character in a portrait and walking beside a house. Appearance carries no stat penalties.

**Choose a past.** A surveyor starts with a mapped floodplain and a former mentor asking for work. A merchant knows a grain supplier and owes a favor. A displaced noble has a claim to an old hall occupied by tenants. Preview the first dilemma before confirming.

**Choose a temperament.** Pick two compatible traits and one ambition. An ambitious founder gains standing for finishing a grand project but feels pressure when a peer takes credit. A patient founder can mediate a longer negotiation but struggles with rushed promises. Show the exact triggers in plain language.

**Build a household.** Start alone, create a sibling or partner, or begin with an adopted heir. Choose one shared memory per starting bond. Starting alone introduces a trusted local contact and keeps later clan formation open.

**Found the clan.** Choose a name, crest, colors and founding pledge. The pledge gives the first generation a public expectation. A clan sworn to shelter newcomers earns supporters for opening housing and faces scrutiny for evictions.

### First playable example

Mira Vale is a patient, ambitious surveyor. Her sister Ren once sold her workshop to pay for Mira’s training. Mira wants to found a trade capital. Ren wants a permanent guild hall. Their affection starts high, but Ren doubts Mira will repay what she owes.

Show both sisters beside the first survey marker. Let the player lay the first road immediately and finish optional biography details later. Save the founder as a reusable preset.

## Relationships and clan life

A person can love you, doubt your judgment and still owe you a favor. Keep those distinctions visible when a decision depends on them.

### How people remember

Track affection and trust separately in each direction. Affection shapes willingness to help at personal cost. Trust determines whether a promise is enough or a signed guarantee is required. Favors record specific obligations with a holder, a debtor and a way to settle them.

Pin a memory to its cause. Selecting “You kept the east bank promise” opens the bridge, the original agreement and the people who witnessed it. Small slights fade. Major betrayals remain until addressed. Children learn family stories through guardians and may question them.

### Relationships players can pursue

Invite someone on a site visit, offer a post, apologize, mentor a child, court a partner or negotiate a marriage. Every invitation shows likely objections. Other adults can decline or suggest different terms. A relationship can deepen through repeated work together without a stream of gifts.

A romance may lead to marriage and a shared household. Partners retain their own ambitions, property and loyalties. Birth, adoption and formally naming a successor all support continuity. An unmarried founder can build a lasting clan.

### What belonging means

The family tree records kinship, partners and adoption. The clan register records membership, offices, pledges and succession eligibility. A close friend can swear into the clan. A sibling can leave it and remain family.

At a seasonal gathering, pick one topic worth playing through, such as who will mentor an heir or where to build a family hall. Let routine gatherings pass automatically. A hall displays portraits and records promises made there.

### Keep the cast familiar

Start with three to five recurring people. Pin favorites and follow them across moves, promotions and retirement. Give each a recognizable silhouette, a regular destination and an opinion on one local issue.

## Governors and delegated cities

Appoint a person to run each city. The founder can personally govern the capital. Delegation should let players spend an hour designing a favorite district without losing control elsewhere.

### The appointment

Compare candidates by competence, priorities, ties to local groups and the first project they intend to fund. Explain the cost of passing over a promised candidate. A capable outsider may need local backing. A beloved cousin may protect a failing family business.

Give the governor a priority, a seasonal spending ceiling, a minimum reserve and protected sites. Choose which actions require approval. Default to approval for demolition, borrowing and grants of permanent rights.

### Three candidates for the same town

**Ren Vale, guild organizer.** Wants reliable freight access. She will hire local carriers and favor a warehouse road. She asks for a guild seat if the town becomes profitable.

**Ivo Sen, physician.** Wants every household within walking distance of clean water. He repairs wells before approving new housing. He opposes moving the clinic even if the new site is cheaper.

**Tala Orr, your protégé.** Wants to prove she can run a city independently. She accepts a tight budget but may refuse a second term if every decision is overturned.

### How a governor acts

Each season, identify unmet needs, discard illegal or unaffordable plans and rank the remaining projects by public need, mandate and personal ambition. Keep an explanation for the winning choice and the best rejected alternative. If nothing fits, ask for a decision once and hold spending.

Opening a governed city lets you inspect, amend or take over its plan. A manual order reserves its site and budget so the governor cannot undo it next season. Dismissal transfers the ledger and unfinished work. Personal loyalties stay with the departing governor.

## Schemes and political pressure

A scheme is a sustained attempt to change a specific decision. The target might be a council vote, a trade charter or the next governorship.

### How to pursue a scheme

**Set the objective.** Select a person or institution and a concrete outcome. Show the legal route alongside any covert option. Begin with one active personal scheme so attention matters.

**Recruit support.** Ask a witness, spend a favor or promise a future concession. Participants judge the request against their loyalties and exposure. Show known reasons for refusal and mark unknown motives as uncertain.

**Commit time.** Each season choose whether to gather evidence, approach a supporter or act. Track support and exposure independently. A public hearing can increase both. Reveal deadlines and the consequences of discovery before committing.

**Resolve and remember.** Compare pledged support with the published requirement at the deadline. Exposure can trigger an inquiry even after success. Record who helped and who learned about it. Allow withdrawal while keeping promises already made.

### Example scheme to end a toll charter

Ren holds the east bridge tolls. Three of five councilors must vote to buy back the charter before winter. Two already support you. The deciding councilor wants proof that carts are being overcharged.

Order a public audit and pay for a clerk, or persuade Ren’s bookkeeper to share receipts privately. A public audit takes two seasons. Private evidence arrives sooner but puts the bookkeeper’s position at risk if the source becomes known.

Winning authorizes a purchase from the treasury. It does not erase the debt. Losing leaves the tolls in force. You can still build another crossing, renegotiate with Ren or move trade to a different district.

### When others scheme

A rival courting your heir leaves clues through meetings and changed endorsements. Offer a conversation, a counterproposal or acceptance. Give advance warning before a player can lose an office. A private disagreement should never silently delete a building.

## Succession and the wider world

The city keeps its history when the player changes characters. The new ruler inherits a physical place, public contracts and a personal relationship with the people who live there.

### Preparing an heir

Name an eligible adult clan member or designate a younger heir with a regent. Publish the choice to see objections. A child can accompany a guardian on inspections. Later, an apprenticeship or a small governorship gives the heir their own record of decisions.

At retirement or death, show a handover with unfinished projects, treasury obligations, disputed offices and personal favors that expire. The designated heir takes control under the founding charter. A contested council can limit discretionary spending until the dispute is settled. Essential services continue.

If the clan has no eligible successor, offer a last opportunity to admit and nominate a trusted adult. If the player declines, close the family chronicle and allow a new house to continue in the same world.

### A reason to visit another city

A hill town supplies timber but imports grain. A river town has fertile land and scarce building materials. Negotiate quantities, prices, transport capacity and a review date. A shipment leaves the origin once and arrives after travel time. A delayed cart remains in transit.

Secure a second town through a negotiated charter or founding expedition. A marriage may introduce a willing sponsor. Control requires a separate agreement. A player who stays in one town can develop the same trade connections through diplomacy.

### Campaign goals

Offer optional ambitions such as sustaining two self-sufficient towns through a winter, completing a public academy or peacefully transferring power to a former rival’s child. On succession, show a before-and-after city view and let the next generation choose its own goal.

## A first session in Reedbank

This proposed playtest follows Mira and Ren. The timing is a pacing target. Players can pause or solve the problem early.

### Minutes 0 to 10

Create Mira and choose the memory of Ren selling her workshop. From the world map, inspect Reedbank and its upstream farms. Enter town, trace a road along the river and mark the first housing plots. A household moves in once the well opens.

### Minutes 10 to 25

The first grain delivery arrives late. Select a hungry home and follow the route back to a cart queue at the bridge. Timber wagons are using the same crossing. Ren walks over from the guild office to offer financing.

### Minutes 25 to 40

**Take Ren’s offer.** Pick the crossing site and build now. Ren collects tolls for eight seasons. Her support grows as carriers join her guild. Show the expiry date on the bridge.

**Build a bypass.** Spend the town’s reserve on a freight road. Grain arrives sooner, but the next well must wait. Ren accepts the decision if Mira never promised her the work.

**Change the neighborhood.** Open a market upstream and build homes nearby. Fewer carts cross the river. Residents now want a school on their side, creating a new reason to invest there.

### Minutes 40 to 60

Visit the hill town and arrange timber deliveries. Ask Ren or Ivo to manage Reedbank while you inspect the trade route. On returning, see what the governor funded and why. If Ren holds the tolls, disclose her interest before giving her authority over roads.

### A generation later

Load a later test scenario. The original charter expired years ago. A plaque names the builder and the guild still owns the adjoining warehouses. Ask the player who Ren was and why this part of town looks the way it does.

## Visual direction and interface

Aim for the warmth of a hand-painted manga town in a fully navigable 3D valley. Roads, rooflines and faces must stay readable at their intended camera distances.

### Three camera distances

**World.** Layer painted terrain over shallow relief. Rivers catch the light and settlement silhouettes change with growth. Use clan crests and border patterns alongside color so political control remains clear.

**City.** Use stylized proportions, stepped shadows and restrained ink edges. Reedbank has indigo tile, pale plaster, timber arcades and vermilion ferry flags. A roof rack of grain sacks identifies a market from above. Empty racks tell the same story as the food ledger.

**Character.** Give named people expressive eyes, distinct hair shapes and a signature garment that survives changes of office. Ren keeps her brass measuring chain as she ages. Match her portrait, street model and family-tree likeness.

### Screen layout

Keep time, cash flow and food reserves along the top. Put construction tools along the bottom and pinned portraits at the side. Selecting a building opens its workers, access, owner and history. Selecting a person opens their current goal, relationships and places.

Use a short manga panel for a turning point such as adoption, betrayal or the opening of a family landmark. Keep the affected street visible behind it. Ordinary updates stay in the digest. Provide scalable type, reduced camera motion and icons paired with text.

### First art test

Build one graybox street with a bridge, a market and six houses. Paint a single target frame at city height and a close portrait of Ren. Check that testers can spot the stalled carts at a glance and recognize Ren after a change of clothes before commissioning a larger asset set.

## First playable scope and decision gates

Prove that a physical city problem can create a personal story before investing in a large world.

### Build in this order

**1   A working neighborhood.** One river, roads, bridge, housing, farm, timber yard, well, market and granary. Simulate finite freight capacity and household access. Reproduce the 80-household shortage and verify at least two spatial solutions without scripted outcomes.

**2   A founder and a governor.** Add a small creator, three recurring characters, one family tie, one pledge and one appointment. Make the bridge agreement playable. Save and reload its terms, ownership, memories and expiry.

**3   Two connected towns.** Add a regional view, a second visitable town and one trade agreement. Run a season with either city open and compare stocks, funds and governor decisions. Switching views must produce identical results for identical orders.

**4   A family handover.** Add adoption or nomination, one council scheme and a retirement scenario. Verify that the successor keeps the city and contracts while personal trust changes. Use a time skip to test this before building a full life simulation.

### How we decide whether to expand

Run five first-time sessions. Aim for four players to diagnose the crossing without coaching, three to remember the governor’s name and motive the next day, and at least two different viable city layouts across the group. Ask which decision they would change as heir. These are proposed gates, not test results.

If players ignore people, strengthen the consequences of appointments. If they wait for dialogue to fix shortages, improve the construction previews. If map switching feels like chores, improve mandates and alerts before adding a third city.

### Decisions to defer

Keep warfare, multiplayer, procedural continents, elaborate magic systems and a full royal court outside the first playable. Choose the engine after testing road editing, city performance and character rendering. Decide the final world size and pace of aging from measured play sessions.
