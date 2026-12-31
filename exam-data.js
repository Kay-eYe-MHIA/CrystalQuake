// HO assessment content. Item kinds:
//   text   : free answer (typed or dictated), marked against a rubric. rub = [[label, regex], ...], max = cap.
//   multi  : select all appropriate actions. opts = [[label, v]]; v 1 = correct, 0 = wrong, -1 = dangerous (critical error).
//   single : one best answer. opts as above; 2 marks.
//   triage : one vignette; a = 'red' | 'yellow' | 'green'; 1 mark.
// Marking is simplified from common Malaysian CPG / international guidance. Assessors should review it
// against current local protocols before use.
const EXAM_MIN = 45;            // time limit in minutes (30–60)
const EXAM_PIN = '2468';        // assessor PIN for the marking sheet
const EXAM = [
  {
    id: 'stemi', title: 'Chest pain', stem: 'Encik Rosli, 54, smoker, diabetic. Central crushing chest pain for 1 hour with sweating and vomiting. HR 52, BP 92/60, SpO₂ 96% on air, RR 20. ECG: ST elevation 3 mm in II, III and aVF, ST depression in I and aVL.',
    items: [
      { k: 'text', q: 'Interpret the ECG. State the diagnosis, the likely culprit artery, and which additional ECG leads you would record and why.', max: 5, rub: [
        ['Inferior STEMI', 'inferior'], ['ST elevation MI / STEMI named', 'stemi|st.?elevation (mi|myocard)|myocardial infarct'], ['Right coronary artery', 'rca|right coronary'],
        ['Right-sided leads (V4R) for RV infarct', 'v4r|right.?sided|right ventric|rv (infarct|involve)'], ['Posterior leads V7–V9', 'v7|v8|v9|posterior'], ['Reciprocal changes recognised', 'reciprocal']] },
      { k: 'multi', q: 'Select ALL appropriate actions in the first 10 minutes.', opts: [
        ['Aspirin 300 mg, chewed', 1], ['Second antiplatelet (clopidogrel 300 mg or ticagrelor 180 mg)', 1], ['IV access, continuous monitoring, defibrillator at the bedside', 1],
        ['Inform the MO/specialist now and discuss reperfusion', 1], ['Titrated IV opioid for pain with an antiemetic', 1],
        ['Sublingual GTN, repeat every 5 minutes', -1], ['High-flow oxygen 15 L/min for everyone with chest pain', 0], ['IM diclofenac for the pain', -1], ['Wait for the troponin before treating', -1]] },
      { k: 'text', q: 'The nearest PCI centre is 3 hours away. State your reperfusion strategy with the drug, your time target, THREE absolute contraindications, and what you do afterwards.', max: 7, rub: [
        ['Fibrinolysis / thrombolysis', 'thromboly|fibrinoly|lysis|lyse'], ['Agent named (tenecteplase or streptokinase)', 'tenecteplase|tnk|streptokinase|alteplase'], ['Door-to-needle within 30 minutes', '30 ?min|thirty min|door.?to.?needle'],
        ['Contraindication: previous intracranial haemorrhage', 'intracranial (ha?emorr|bleed)|ich\\b|ha?emorrhagic stroke'], ['Contraindication: recent ischaemic stroke', 'isch(a)?emic stroke|stroke (within|in the last|<)|recent stroke'],
        ['Contraindication: active bleeding / bleeding diathesis', 'active bleed|bleeding diathesis|active internal'], ['Contraindication: suspected aortic dissection', 'dissection'],
        ['Contraindication: intracranial tumour / AVM / recent head injury', 'neoplasm|tumou?r|avm|malformation|head (trauma|injury)'],
        ['Assess for failed lysis (ST resolution < 50% at 60–90 min)', 'st resolution|50 ?%|failed|rescue'], ['Transfer for PCI (pharmaco-invasive / rescue)', 'pharmaco.?invasive|transfer|rescue pci|angiogra|pci']] },
      { k: 'single', u: 'Twenty minutes later: BP 78/50, HR 48, JVP raised, lungs clear. V4R shows ST elevation.', q: 'What is the most appropriate next step?', opts: [
        ['Cautious IV fluid boluses (250 ml aliquots), reassess; atropine for the bradycardia', 1], ['Start a GTN infusion', -1], ['IV frusemide 40 mg', -1], ['IV morphine 10 mg', 0]] },
    ],
  },
  {
    id: 'trauma', title: 'Polytrauma', stem: 'Aiman, 28, motorcyclist hit by a car at high speed. Agitated, RR 36, SpO₂ 84% on a non-rebreather mask, HR 135, BP 80/50, GCS 13. Trachea deviated to the left, right chest hyper-resonant with no breath sounds, neck veins distended. Pelvis tender and unstable.',
    items: [
      { k: 'multi', q: 'Select ALL actions you would do immediately in the primary survey.', opts: [
        ['Call the trauma team / senior help', 1], ['Cervical spine protection and high-flow oxygen', 1], ['Immediate decompression of the right chest', 1], ['Two large-bore IV lines, bloods including GXM', 1], ['Apply a pelvic binder', 1],
        ['Chest X-ray to confirm before decompressing', -1], ['Intubate and ventilate first, then deal with the chest', -1], ['Send for whole-body CT now', -1], ['Log-roll and spring the pelvis repeatedly to check stability', 0]] },
      { k: 'text', q: 'Describe how you decompress this chest and the definitive procedure that follows. Give the anatomical landmarks.', max: 6, rub: [
        ['Needle or finger decompression named', 'needle|finger thoraco|thoracostomy|decompress'], ['Site: 2nd ICS mid-clavicular line or 4th/5th ICS anterior/mid-axillary', '2nd|second|4th|5th|fourth|fifth'],
        ['Line named (mid-clavicular / mid- or anterior axillary)', 'mid.?clavicular|axillary'], ['Large-bore cannula (14/16 G)', '14 ?g|16 ?g|large.?bore|14g|16g'],
        ['Chest tube / intercostal drain', 'chest (tube|drain)|intercostal (drain|catheter)|ctd|icd'], ['Safe triangle / 5th ICS anterior to mid-axillary line', 'safe triangle|5th|fifth'],
        ['Underwater seal', 'underwater|seal'], ['Reassess and repeat chest X-ray', 're.?assess|repeat|cxr|x.?ray']] },
      { k: 'text', u: 'After decompression SpO₂ is 96% but BP is still 80/50, HR 140.', q: 'List the possible sources of bleeding and outline your haemorrhage control and resuscitation plan.', max: 7, rub: [
        ['Sources: chest, abdomen, pelvis, long bones, external', 'abdom|long bone|femur|external|retroperiton|chest|h(a)?emothorax'], ['eFAST', 'e?fast\\b|ultrasound'], ['Pelvic binder', 'binder'],
        ['Blood products early / massive transfusion protocol', 'massive transfusion|mtp|packed cell|prbc|blood (product|transfus)|o.?neg|safe.?o|whole blood'], ['Balanced ratio 1:1:1', '1 ?: ?1|ffp|platelet'],
        ['Tranexamic acid 1 g within 3 hours', 'tranexamic|txa'], ['Permissive hypotension / limit crystalloid', 'permissive|limit(ed)? (crystalloid|fluid)|avoid (excess|large)'],
        ['Early surgical / orthopaedic / interventional radiology involvement', 'surg|ortho|laparotomy|theatre|\\bot\\b|angio|emboli'], ['Prevent hypothermia, correct calcium', 'warm|hypotherm|calcium']] },
      { k: 'single', u: 'eFAST shows free fluid in Morison\'s pouch. BP 74/40 after two units of blood.', q: 'What is the right decision?', opts: [
        ['Emergency laparotomy — he is too unstable for CT', 1], ['CT abdomen with contrast to grade the injury', -1], ['Two more litres of saline, then review', 0], ['Admit to the ward for serial abdominal examination', -1]] },
    ],
  },
  {
    id: 'sepsis', title: 'Fever and confusion', stem: 'Puan Halimah, 67, diabetic. Two days of fever, vomiting and loin pain; confused since this morning. T 39.2 °C, HR 124, BP 82/48, RR 28, SpO₂ 92% on air, GCS 13. Urine cloudy. Capillary glucose 19 mmol/L.',
    items: [
      { k: 'text', q: 'What is her qSOFA score and how do you work it out? State your working diagnosis and the likely source.', max: 5, rub: [
        ['qSOFA 3', 'qsofa.{0,12}3|3 ?/ ?3|score (of|is|=)? ?3|three'], ['Respiratory rate ≥ 22', 'rr|resp'], ['Systolic BP ≤ 100', 'sbp|systolic|bp|blood pressure|hypotens'], ['Altered mentation', 'gcs|confus|mental|mentation|conscious'],
        ['Sepsis / septic shock', 'sepsis|septic'], ['Urinary source / pyelonephritis', 'urin|uti|pyelo|urosepsis|kidney']] },
      { k: 'multi', q: 'Select ALL components of your first-hour management.', opts: [
        ['Serum lactate', 1], ['Blood cultures before antibiotics', 1], ['Broad-spectrum IV antibiotics within the first hour', 1], ['IV crystalloid 30 ml/kg, reassessing as you go', 1], ['Urinary catheter and hourly urine output', 1], ['Oxygen to keep SpO₂ ≥ 94%', 1],
        ['Withhold antibiotics until culture results are back', -1], ['IV frusemide to improve urine output', -1], ['Oral antibiotics and review in the clinic', -1], ['IV hydrocortisone as the first treatment', 0]] },
      { k: 'text', u: 'After 30 ml/kg of crystalloid: MAP 55 mmHg, lactate 5.8 mmol/L, urine output 10 ml in the last hour.', q: 'What is this now called, and what are your next steps?', max: 6, rub: [
        ['Septic shock', 'septic shock'], ['Noradrenaline as first-line vasopressor', 'noradrenalin|norepinephrin|norad'], ['Target MAP ≥ 65', '65'], ['Central / arterial line (do not delay vasopressor for it)', 'central|cvl|cvc|arterial line|art line|peripheral'],
        ['Repeat lactate', 'repeat.{0,20}lactate|lactate.{0,25}(repeat|clear|trend|again)'], ['Source control: imaging for obstruction / abscess, urology', 'source control|ultrasound|ct |kub|obstruct|drain|urolog|nephrostomy'],
        ['ICU / HDU referral', 'icu|hdu|intensive|anaesth|critical care'], ['Hydrocortisone if vasopressor-refractory', 'hydrocort|steroid'], ['Insulin / glucose control', 'insulin|glucose|sugar|dka']] },
    ],
  },
  {
    id: 'nf', title: 'Painful leg', stem: 'Mr Ganesan, 55, poorly controlled diabetes. Left leg pain for 2 days after a small scratch, now unbearable. The calf is tense and swollen, with dusky purple skin, haemorrhagic bullae and crepitus. The erythema has passed the line drawn 2 hours ago. T 38.8 °C, HR 120, BP 95/60.',
    items: [
      { k: 'text', q: 'What is the most likely diagnosis? List the clinical features that distinguish it from simple cellulitis.', max: 5, rub: [
        ['Necrotising fasciitis', 'necroti[sz]ing|nec ?fasc|\\bnf\\b|fasciitis'], ['Pain out of proportion', 'out of proportion|severe pain|disproportion'], ['Haemorrhagic bullae / blisters', 'bulla|blister'], ['Crepitus / gas in tissues', 'crepit|gas'],
        ['Dusky skin / necrosis', 'dusky|necros|purpl|skin (discolo|change)'], ['Rapid progression', 'rapid|progress|spread'], ['Systemic toxicity', 'toxic|sepsis|septic|tachy|hypotens|shock|unwell'], ['Tense oedema / skin anaesthesia beyond the erythema', 'tense|woody|an(a)?esthesia|numb']] },
      { k: 'multi', q: 'Select ALL appropriate actions now.', opts: [
        ['IV fluid resuscitation', 1], ['Blood cultures, then broad-spectrum IV antibiotics including clindamycin', 1], ['URGENT surgical/orthopaedic referral for debridement tonight', 1], ['Glucose, ketones and blood gas; start insulin if needed', 1], ['IV analgesia', 1], ['Inform the MO/specialist and keep nil by mouth', 1],
        ['Arrange an MRI and refer when the report is ready', -1], ['Oral cloxacillin, elevate the leg, review tomorrow', -1], ['Incise the bullae at the bedside and send home', -1]] },
      { k: 'text', q: 'Name the laboratory risk score used for this condition and its components. How do you interpret it, and can a low score rule the diagnosis out?', max: 6, rub: [
        ['LRINEC score', 'lrinec'], ['CRP', 'crp|c.?reactive'], ['White cell count', 'wcc|wbc|white (cell|blood|count)|twc|leu[ck]ocyte'], ['Haemoglobin', 'h(a)?emoglobin|\\bhb\\b'], ['Sodium', 'sodium|\\bna\\b'], ['Creatinine', 'creatinine'], ['Glucose', 'glucose|sugar'],
        ['Score ≥ 6 suspicious, ≥ 8 high risk', '\\b6\\b|\\b8\\b|six|eight'], ['A low score does not exclude it — clinical diagnosis, do not delay surgery', 'not (exclude|rule)|clinical|cannot|can\\\'?t|does ?n.?t']] },
      { k: 'single', q: 'What is the definitive treatment?', opts: [
        ['Emergency surgical exploration and radical debridement', 1], ['Seven days of IV antibiotics, operate if no improvement', -1], ['Hyperbaric oxygen', 0], ['Needle aspiration of the bullae', 0]] },
    ],
  },
  {
    id: 'ugib', title: 'Vomiting blood', stem: 'Mr Lee, 49, heavy alcohol use. Three large fresh haematemeses (about 1 litre) and black stool today. Drowsy, HR 130, BP 78/40, RR 24, cold peripheries. Jaundiced, spider naevi, ascites.',
    items: [
      { k: 'multi', q: 'Select ALL appropriate immediate actions.', opts: [
        ['Two large-bore IV lines; FBC, coagulation, renal/liver profile, GXM 4–6 units', 1], ['Activate blood early; transfuse without waiting for the Hb', 1], ['Protect the airway: left lateral, suction, consider intubation', 1], ['IV terlipressin (or octreotide)', 1], ['IV ceftriaxone 1 g', 1], ['IV proton pump inhibitor', 1], ['Urgent referral for endoscopy (surgical/gastro on call)', 1],
        ['Three litres of saline fast, aiming for a systolic of 120', -1], ['Oral propranolol now to lower portal pressure', -1], ['Iced-water gastric lavage through a nasogastric tube', 0], ['Wait for the haemoglobin before giving blood', -1]] },
      { k: 'text', q: 'State your transfusion targets and how you would correct coagulopathy in this suspected variceal bleed.', max: 5, rub: [
        ['Restrictive Hb target 7–8 g/dL', '\\b7\\b|\\b8\\b|70|80|restrictive'], ['Avoid over-transfusion (raises portal pressure / rebleeding)', 'over.?transfus|portal pressure|rebleed|avoid (excess|over)'], ['Platelets if < 50', 'platelet'],
        ['FFP / cryoprecipitate for INR > 1.5 or low fibrinogen', 'ffp|fresh frozen|cryo|fibrinogen|inr'], ['Vitamin K', 'vitamin k|vit k|phytomenadione'], ['Massive transfusion protocol / balanced products', 'massive transfusion|mtp|1 ?: ?1'], ['Calcium replacement', 'calcium']] },
      { k: 'text', q: 'Name a risk score used in upper GI bleeding, state when endoscopy should be done, and describe your options if bleeding cannot be controlled.', max: 6, rub: [
        ['Glasgow-Blatchford or Rockall score', 'blatchford|gbs|rockall|aims65'], ['Endoscopy after resuscitation, within 12 hours for suspected varices (24 h otherwise)', '12 ?h|twelve|24 ?h|urgent|after resus|within'],
        ['Variceal band ligation', 'band|ligation|evl'], ['Balloon tamponade (Sengstaken-Blakemore) as a bridge', 'sengstaken|blakemore|balloon|tamponade|minnesota'], ['Intubate before balloon / endoscopy', 'intubat'],
        ['TIPS / interventional radiology', 'tips|shunt|radiolog|emboli'], ['Surgery / ICU escalation', 'surg|icu|hdu']] },
    ],
  },
  {
    id: 'triage', title: 'Triage counter', stem: 'You are covering the primary triage counter. Assign each patient to Zon Merah (critical), Zon Kuning (semi-critical) or Zon Hijau (non-critical).', shuffle: true,
    items: [
      { k: 'triage', q: '60-year-old man, chest pain for 30 minutes, sweaty and pale. HR 110, BP 85/50.', a: 'red' },
      { k: 'triage', q: '25-year-old woman twisted her ankle playing futsal. Walks in limping. Vital signs normal.', a: 'green' },
      { k: 'triage', q: '8-year-old with asthma. Speaks in phrases, RR 36, SpO₂ 93% on air, alert.', a: 'yellow' },
      { k: 'triage', q: '35-year-old man fell 3 metres from a ladder. GCS 15, vital signs normal, deformed forearm, back pain.', a: 'yellow' },
      { k: 'triage', q: '70-year-old woman found unresponsive. GCS 6, snoring respiration.', a: 'red' },
      { k: 'triage', q: '30-year-old woman, fever and runny nose for 3 days, eating and drinking. T 37.9 °C, other vital signs normal.', a: 'green' },
      { k: 'triage', q: '45-year-old man, known epilepsy, still fitting on arrival after 10 minutes.', a: 'red' },
      { k: 'triage', q: '65-year-old man unable to pass urine since morning, severe suprapubic pain. HR 96, BP 150/90.', a: 'yellow' },
    ],
  },
  {
    id: 'dengue', title: 'Day 5 of fever', stem: 'Cik Mei Ling, 26, 55 kg. Fever for 5 days, afebrile since last night. Now persistent vomiting, abdominal pain and lethargy. HR 118, BP 100/85, CRT 3 s, cold peripheries. FBC: HCT 48% (was 38% on day 3), platelets 32, WCC 2.1. NS1 positive.',
    items: [
      { k: 'text', q: 'Which phase of dengue is she in? List the warning signs present and classify her illness.', max: 6, rub: [
        ['Critical phase', 'critical'], ['Warning sign: abdominal pain', 'abdominal pain|abdo'], ['Warning sign: persistent vomiting', 'vomit'], ['Warning sign: lethargy', 'letharg'],
        ['Rising haematocrit with rapidly falling platelets', 'h(a)?ematocrit|hct|platelet'], ['Narrow pulse pressure (≤ 20 mmHg)', 'pulse pressure|narrow'],
        ['Compensated shock', 'compensated'], ['Severe dengue / dengue shock syndrome', 'severe dengue|shock syndrome|dss|dengue shock']] },
      { k: 'multi', q: 'Select ALL appropriate actions now.', opts: [
        ['IV isotonic crystalloid 5–10 ml/kg over 1 hour, then reassess', 1], ['HCT before and after the fluid bolus', 1], ['Admit to HDU/ward with hourly vital signs and strict intake/output charting', 1], ['GXM, liver and renal profile, glucose, blood gas/lactate', 1], ['Notify the case to the district health office', 1],
        ['Prophylactic platelet transfusion for a count of 32', 0], ['Ibuprofen for the abdominal pain', -1], ['IM tramadol', -1], ['Discharge with a dengue monitoring card and review tomorrow', -1], ['Two litres of saline as fast as possible', 0]] },
      { k: 'text', u: 'Three hours later, after two fluid boluses: HR 128, BP 85/70, abdomen distended. HCT has FALLEN from 48% to 36%.', q: 'How do you interpret this, and what will you do?', max: 5, rub: [
        ['Significant / occult bleeding', 'bleed|h(a)?emorrhage'], ['Transfuse packed cells or fresh whole blood', 'packed cell|prbc|whole blood|blood transfus|transfus'], ['Dose 5–10 ml/kg packed cells', '5.{0,6}10|ml ?/ ?kg|10 ?ml|5 ?ml'],
        ['Check ABCS: acidosis, bleeding, calcium, sugar', 'abcs|acidosis|calcium|sugar|glucose'], ['More crystalloid alone is wrong', 'not (give|more)|avoid|stop (the )?(crystalloid|fluid)|overload'], ['Escalate: ICU / specialist', 'icu|hdu|specialist|intensive|senior|consultant'], ['Look for the source (GI bleed)', 'gi |gastro|mel(a)?ena|source']] },
    ],
  },
];
