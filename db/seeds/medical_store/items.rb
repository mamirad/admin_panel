# db/seeds/medicine_items.rb
# Run with: rails runner db/seeds/medicine_items.rb
#
# NOTE: Change product_kind and unit_of_measure values below
# to match the enums defined in your Item model.

# ---------- Settings (edit these to match your enums) ----------
KIND_MEDICINE   = :finished_good
KIND_SUPPLEMENT = :finished_good
KIND_SUPPLY     = :finished_good

UOM_BOX    = :box
UOM_BOTTLE = :bottle
UOM_VIAL   = :vial
UOM_TUBE   = :tube
UOM_PIECE  = :pcs

# ---------- Helpers ----------
ITEMS = []

def code(str)
  str.upcase.gsub(/[^A-Z0-9]+/, '-').gsub(/^-|-$/, '')
end

# data: multi-line string, each line "Drug Name|strength1,strength2"
# packs: pack sizes to generate for every drug + strength
def build(data, prefix:, form:, packs:, kind:, uom:)
  data.each_line do |line|
    line = line.strip
    next if line.empty?
    drug, strengths = line.split('|')
    strengths.split(',').each do |strength|
      packs.each do |pack|
        name = "#{drug} #{strength} #{form} (#{pack})"
        ITEMS << {
          sku: "#{prefix}-#{code("#{drug} #{strength} #{pack}")}",
          name: name,
          product_kind: :finished_good,
          unit_of_measure: uom
        }
      end
    end
  end
end

# ---------- 1. TABLETS ----------
TABLETS = <<~DATA
  Paracetamol|500mg,650mg,1g
  Ibuprofen|200mg,400mg,600mg
  Diclofenac Sodium|25mg,50mg,75mg,100mg
  Naproxen|250mg,500mg
  Aspirin|75mg,100mg,300mg,500mg
  Mefenamic Acid|250mg,500mg
  Etoricoxib|60mg,90mg,120mg
  Tramadol|50mg,100mg
  Ketorolac|10mg,30mg
  Meloxicam|7.5mg,15mg
  Aceclofenac|100mg,200mg
  Piroxicam|10mg,20mg
  Nimesulide|100mg
  Indomethacin|25mg,50mg
  Azithromycin|250mg,500mg
  Clarithromycin|250mg,500mg
  Ciprofloxacin|250mg,500mg,750mg
  Levofloxacin|250mg,500mg,750mg
  Moxifloxacin|400mg
  Ofloxacin|200mg,400mg
  Norfloxacin|400mg
  Cefuroxime|250mg,500mg
  Cefixime|200mg,400mg
  Cefpodoxime|100mg,200mg
  Cefadroxil|500mg,1g
  Co-Amoxiclav|375mg,625mg,1g
  Metronidazole|200mg,400mg,500mg
  Tinidazole|500mg,1g
  Ornidazole|500mg
  Doxycycline|100mg
  Trimethoprim-Sulfamethoxazole|480mg,960mg
  Nitrofurantoin|50mg,100mg
  Linezolid|600mg
  Erythromycin|250mg,500mg
  Penicillin V|250mg,500mg
  Isoniazid|100mg,300mg
  Ethambutol|400mg,800mg
  Pyrazinamide|500mg
  Fluconazole|50mg,150mg,200mg
  Terbinafine|250mg
  Albendazole|200mg,400mg
  Mebendazole|100mg,500mg
  Ivermectin|3mg,6mg,12mg
  Praziquantel|600mg
  Hydroxychloroquine|200mg,400mg
  Chloroquine|250mg
  Artemether-Lumefantrine|20/120mg
  Primaquine|7.5mg,15mg
  Acyclovir|200mg,400mg,800mg
  Valacyclovir|500mg,1g
  Amlodipine|2.5mg,5mg,10mg
  Atenolol|25mg,50mg,100mg
  Metoprolol|25mg,50mg,100mg
  Bisoprolol|2.5mg,5mg,10mg
  Carvedilol|3.125mg,6.25mg,12.5mg,25mg
  Propranolol|10mg,20mg,40mg,80mg
  Losartan|25mg,50mg,100mg
  Valsartan|40mg,80mg,160mg,320mg
  Telmisartan|20mg,40mg,80mg
  Irbesartan|75mg,150mg,300mg
  Candesartan|4mg,8mg,16mg
  Olmesartan|10mg,20mg,40mg
  Enalapril|2.5mg,5mg,10mg,20mg
  Lisinopril|2.5mg,5mg,10mg,20mg
  Ramipril|1.25mg,2.5mg,5mg,10mg
  Perindopril|2mg,4mg,8mg
  Captopril|12.5mg,25mg,50mg
  Hydrochlorothiazide|12.5mg,25mg,50mg
  Furosemide|20mg,40mg,80mg
  Spironolactone|25mg,50mg,100mg
  Torsemide|10mg,20mg
  Indapamide|1.5mg,2.5mg
  Nifedipine|10mg,20mg,30mg
  Diltiazem|30mg,60mg,90mg
  Verapamil|40mg,80mg,120mg
  Isosorbide Mononitrate|10mg,20mg,40mg
  Clopidogrel|75mg
  Atorvastatin|10mg,20mg,40mg,80mg
  Rosuvastatin|5mg,10mg,20mg,40mg
  Simvastatin|10mg,20mg,40mg
  Pravastatin|10mg,20mg,40mg
  Fenofibrate|145mg,160mg
  Digoxin|0.0625mg,0.125mg,0.25mg
  Warfarin|1mg,3mg,5mg
  Rivaroxaban|10mg,15mg,20mg
  Apixaban|2.5mg,5mg
  Amiodarone|100mg,200mg
  Ranolazine|500mg,1000mg
  Trimetazidine|20mg,35mg
  Clonidine|0.1mg,0.15mg
  Methyldopa|250mg,500mg
  Hydralazine|25mg,50mg
  Prazosin|1mg,2mg,5mg
  Doxazosin|1mg,2mg,4mg
  Metformin|500mg,850mg,1000mg
  Glimepiride|1mg,2mg,3mg,4mg
  Gliclazide|40mg,80mg
  Glibenclamide|2.5mg,5mg
  Glipizide|5mg,10mg
  Pioglitazone|15mg,30mg,45mg
  Sitagliptin|25mg,50mg,100mg
  Vildagliptin|50mg
  Linagliptin|5mg
  Empagliflozin|10mg,25mg
  Dapagliflozin|5mg,10mg
  Repaglinide|0.5mg,1mg,2mg
  Acarbose|50mg,100mg
  Pantoprazole|20mg,40mg
  Esomeprazole|20mg,40mg
  Rabeprazole|10mg,20mg
  Ranitidine|150mg,300mg
  Famotidine|20mg,40mg
  Domperidone|10mg
  Metoclopramide|10mg
  Ondansetron|4mg,8mg
  Loperamide|2mg
  Hyoscine Butylbromide|10mg
  Mebeverine|135mg
  Bisacodyl|5mg
  Mesalazine|400mg,800mg
  Sucralfate|1g
  Itopride|50mg
  Levosulpiride|25mg,75mg
  Cetirizine|5mg,10mg
  Loratadine|10mg
  Fexofenadine|60mg,120mg,180mg
  Levocetirizine|5mg
  Desloratadine|5mg
  Chlorpheniramine|4mg
  Montelukast|4mg,5mg,10mg
  Salbutamol|2mg,4mg
  Theophylline|100mg,200mg,300mg
  Prednisolone|5mg,10mg,20mg
  Prednisone|5mg,10mg,20mg
  Dexamethasone|0.5mg,4mg
  Methylprednisolone|4mg,16mg
  Hydrocortisone|10mg,20mg
  Deflazacort|6mg,30mg
  Acetylcysteine|600mg
  Ambroxol|30mg
  Bromhexine|8mg
  Alprazolam|0.25mg,0.5mg,1mg
  Diazepam|2mg,5mg,10mg
  Lorazepam|1mg,2mg
  Clonazepam|0.5mg,1mg,2mg
  Sertraline|25mg,50mg,100mg
  Escitalopram|5mg,10mg,20mg
  Paroxetine|10mg,20mg,30mg
  Amitriptyline|10mg,25mg,50mg
  Mirtazapine|15mg,30mg
  Venlafaxine|37.5mg,75mg
  Bupropion|150mg,300mg
  Olanzapine|2.5mg,5mg,10mg
  Risperidone|1mg,2mg,3mg,4mg
  Quetiapine|25mg,100mg,200mg,300mg
  Aripiprazole|5mg,10mg,15mg
  Haloperidol|0.5mg,1.5mg,5mg
  Lithium Carbonate|300mg,400mg
  Carbamazepine|200mg,400mg
  Sodium Valproate|200mg,500mg
  Levetiracetam|250mg,500mg,750mg,1000mg
  Lamotrigine|25mg,50mg,100mg
  Phenytoin|50mg,100mg
  Topiramate|25mg,50mg,100mg
  Zolpidem|5mg,10mg
  Donepezil|5mg,10mg
  Memantine|5mg,10mg,20mg
  Levodopa-Carbidopa|100/25mg,250/25mg
  Pramipexole|0.25mg,0.5mg,1mg
  Sumatriptan|50mg,100mg
  Rizatriptan|5mg,10mg
  Flunarizine|5mg,10mg
  Betahistine|8mg,16mg,24mg
  Cinnarizine|25mg
  Baclofen|10mg,25mg
  Tizanidine|2mg,4mg
  Methocarbamol|500mg
  Cyclobenzaprine|5mg,10mg
  Thiocolchicoside|4mg,8mg
  Levothyroxine|25mcg,50mcg,75mcg,100mcg,125mcg
  Carbimazole|5mg,10mg,20mg
  Finasteride|1mg,5mg
  Sildenafil|25mg,50mg,100mg
  Tadalafil|5mg,10mg,20mg
  Alendronate|10mg,70mg
  Folic Acid|1mg,5mg
  Ferrous Sulfate|200mg,325mg
  Tranexamic Acid|250mg,500mg
  Norethisterone|5mg
  Medroxyprogesterone|5mg,10mg
  Letrozole|2.5mg
  Clomiphene|50mg,100mg
  Misoprostol|200mcg
  Cabergoline|0.5mg
  Allopurinol|100mg,300mg
  Colchicine|0.5mg,1mg
  Febuxostat|40mg,80mg
  Methotrexate|2.5mg,10mg
  Azathioprine|50mg
  Tamoxifen|10mg,20mg
  Anastrozole|1mg
  Potassium Chloride|600mg
  Sodium Bicarbonate|500mg
DATA

build(TABLETS, prefix: 'TAB', form: 'Tablet', packs: %w[10s 14s 20s 28s 30s 100s],
      kind: KIND_MEDICINE, uom: UOM_BOX)

# ---------- 2. CAPSULES ----------
CAPSULES = <<~DATA
  Amoxicillin|250mg,500mg
  Ampicillin|250mg,500mg
  Cloxacillin|250mg,500mg
  Flucloxacillin|250mg,500mg
  Cephalexin|250mg,500mg
  Clindamycin|150mg,300mg
  Doxycycline|100mg
  Rifampicin|150mg,300mg,450mg,600mg
  Omeprazole|10mg,20mg,40mg
  Esomeprazole|20mg,40mg
  Lansoprazole|15mg,30mg
  Fluoxetine|10mg,20mg,40mg
  Gabapentin|100mg,300mg,400mg
  Pregabalin|25mg,50mg,75mg,150mg,300mg
  Duloxetine|20mg,30mg,60mg
  Tamsulosin|0.2mg,0.4mg
  Dutasteride|0.5mg
  Itraconazole|100mg
  Oseltamivir|30mg,45mg,75mg
  Celecoxib|100mg,200mg
  Racecadotril|100mg
  Orlistat|60mg,120mg
  Isotretinoin|10mg,20mg
  Loperamide|2mg
  Diclofenac SR|100mg
  Vitamin E|200IU,400IU
  Fish Oil Omega-3|500mg,1000mg
  Calcitriol|0.25mcg,0.5mcg
  Coenzyme Q10|30mg,100mg,200mg
  Vitamin D3|1000IU,5000IU,50000IU
DATA

build(CAPSULES, prefix: 'CAP', form: 'Capsule', packs: %w[10s 14s 20s 30s 60s 100s],
      kind: KIND_MEDICINE, uom: UOM_BOX)

# ---------- 3. SYRUPS & SUSPENSIONS ----------
SYRUPS = <<~DATA
  Paracetamol|120mg/5ml,250mg/5ml
  Ibuprofen|100mg/5ml,200mg/5ml
  Ibuprofen + Paracetamol|100/162.5mg per 5ml
  Amoxicillin|125mg/5ml,250mg/5ml
  Co-Amoxiclav|156mg/5ml,312mg/5ml,457mg/5ml
  Azithromycin|200mg/5ml
  Cefixime|100mg/5ml
  Cefuroxime|125mg/5ml,250mg/5ml
  Cefpodoxime|40mg/5ml
  Cephalexin|125mg/5ml,250mg/5ml
  Clarithromycin|125mg/5ml,250mg/5ml
  Erythromycin|125mg/5ml,200mg/5ml
  Metronidazole|200mg/5ml
  Cetirizine|5mg/5ml
  Levocetirizine|2.5mg/5ml
  Loratadine|5mg/5ml
  Chlorpheniramine|2mg/5ml
  Salbutamol|2mg/5ml
  Ambroxol|15mg/5ml,30mg/5ml
  Bromhexine|4mg/5ml
  Dextromethorphan|15mg/5ml
  Guaifenesin|100mg/5ml
  Lactulose|10g/15ml
  Domperidone|5mg/5ml
  Ondansetron|4mg/5ml
  Zinc Sulfate|20mg/5ml
  Prednisolone|5mg/5ml
  Albendazole|200mg/5ml
  Mebendazole|100mg/5ml
  Montelukast|4mg/5ml
  Levetiracetam|100mg/ml
  Sodium Valproate|200mg/5ml
  Ranitidine|75mg/5ml
  Sucralfate|1g/5ml
  Potassium Chloride|1.5g/15ml
  Multivitamin|Standard,Plus Iron
  Iron Polymaltose|50mg/5ml
  Calcium + Vitamin D3|250mg/5ml
  Antacid Gel|Standard,Plus Simethicone
  Cough Syrup|Dry,Productive,Herbal
DATA

build(SYRUPS, prefix: 'SYP', form: 'Syrup', packs: %w[60ml 90ml 100ml 120ml 200ml],
      kind: KIND_MEDICINE, uom: UOM_BOTTLE)

# ---------- 4. INJECTIONS & INFUSIONS ----------
INJECTIONS = <<~DATA
  Ceftriaxone|250mg,500mg,1g,2g
  Cefotaxime|250mg,500mg,1g
  Cefazolin|500mg,1g
  Ceftazidime|500mg,1g,2g
  Cefepime|500mg,1g,2g
  Cefoperazone + Sulbactam|1g,2g
  Amikacin|100mg,250mg,500mg
  Gentamicin|40mg,80mg
  Vancomycin|500mg,1g
  Meropenem|500mg,1g
  Piperacillin + Tazobactam|2.25g,4.5g
  Ampicillin|250mg,500mg,1g
  Amoxicillin + Clavulanate|600mg,1.2g
  Azithromycin|500mg
  Ciprofloxacin Infusion|200mg/100ml,400mg/200ml
  Metronidazole Infusion|500mg/100ml
  Diclofenac|75mg/3ml
  Ketorolac|30mg/ml
  Tramadol|50mg/ml,100mg/2ml
  Paracetamol Infusion|1g/100ml
  Ondansetron|4mg/2ml,8mg/4ml
  Metoclopramide|10mg/2ml
  Pantoprazole|40mg
  Omeprazole|40mg
  Ranitidine|50mg/2ml
  Dexamethasone|4mg/ml,8mg/2ml
  Hydrocortisone|100mg,250mg
  Methylprednisolone|40mg,125mg,500mg,1g
  Furosemide|20mg/2ml
  Adrenaline|1mg/ml
  Atropine|0.6mg/ml
  Lignocaine|1%,2%
  Bupivacaine|0.25%,0.5%
  Heparin|5000IU/ml
  Enoxaparin|20mg,40mg,60mg,80mg,100mg
  Insulin Regular|100IU/ml
  Insulin NPH|100IU/ml
  Insulin Mixtard 30/70|100IU/ml
  Insulin Glargine|100IU/ml
  Insulin Aspart|100IU/ml
  Insulin Lispro|100IU/ml
  Vitamin B12|1000mcg/ml
  Vitamin K|10mg/ml
  Vitamin C|500mg/5ml
  Diazepam|10mg/2ml
  Haloperidol|5mg/ml
  Promethazine|25mg/ml
  Hyoscine Butylbromide|20mg/ml
  Dicyclomine|10mg/ml
  Oxytocin|5IU,10IU
  Tranexamic Acid|500mg/5ml
  Phenytoin|250mg/5ml
  Levetiracetam|500mg/5ml
  Magnesium Sulphate|50%
  Calcium Gluconate|10%
  Potassium Chloride|15%
  Sodium Bicarbonate|8.4%
  Normal Saline 0.9%|100ml,250ml,500ml,1000ml
  Ringer Lactate|500ml,1000ml
  Dextrose 5%|100ml,250ml,500ml,1000ml
  Dextrose Saline|500ml,1000ml
  Sterile Water for Injection|5ml,10ml
DATA

build(INJECTIONS, prefix: 'INJ', form: 'Injection', packs: ['1 Vial', '5 Vials', '10 Vials', '50 Vials'],
      kind: KIND_MEDICINE, uom: UOM_VIAL)

# ---------- 5. CREAMS, OINTMENTS & GELS ----------
TOPICALS = <<~DATA
  Clotrimazole Cream|1%
  Miconazole Cream|2%
  Ketoconazole Cream|2%
  Terbinafine Cream|1%
  Hydrocortisone Cream|0.5%,1%
  Betamethasone Cream|0.025%,0.05%,0.1%
  Clobetasol Cream|0.05%
  Mometasone Cream|0.1%
  Fusidic Acid Cream|2%
  Mupirocin Ointment|2%
  Silver Sulfadiazine Cream|1%
  Povidone Iodine Ointment|5%,10%
  Neomycin Ointment|0.5%
  Acyclovir Cream|5%
  Diclofenac Gel|1%,1.16%
  Ibuprofen Gel|5%,10%
  Piroxicam Gel|0.5%
  Methyl Salicylate Ointment|10%,25%
  Lidocaine Gel|2%
  Permethrin Cream|5%
  Benzyl Benzoate Lotion|25%
  Adapalene Gel|0.1%,0.3%
  Benzoyl Peroxide Gel|2.5%,5%,10%
  Tretinoin Cream|0.025%,0.05%,0.1%
  Clindamycin Gel|1%
  Tacrolimus Ointment|0.03%,0.1%
  Calamine Lotion|Standard
  Zinc Oxide Ointment|10%,15%
  Petroleum Jelly|Plain
  Urea Cream|10%,20%
  Salicylic Acid Ointment|3%,6%
  Metronidazole Gel|0.75%
  Hydroquinone Cream|2%,4%
  Nystatin Cream|100000IU/g
  Glyceryl Trinitrate Ointment|0.2%,0.4%
  Heparin Gel|Standard
  Pimecrolimus Cream|1%
  Calcipotriol Ointment|0.005%
  Azelaic Acid Cream|15%,20%
  Gentamicin Cream|0.1%
DATA

build(TOPICALS, prefix: 'TOP', form: 'Topical', packs: %w[5g 10g 15g 20g 30g 50g],
      kind: KIND_MEDICINE, uom: UOM_TUBE)

# ---------- 6. EYE / EAR / NASAL DROPS ----------
DROPS = <<~DATA
  Ciprofloxacin Eye Drops|0.3%
  Moxifloxacin Eye Drops|0.5%
  Tobramycin Eye Drops|0.3%
  Chloramphenicol Eye Drops|0.5%
  Dexamethasone Eye Drops|0.1%
  Prednisolone Acetate Eye Drops|1%
  Timolol Eye Drops|0.25%,0.5%
  Latanoprost Eye Drops|0.005%
  Brimonidine Eye Drops|0.2%
  Dorzolamide Eye Drops|2%
  Olopatadine Eye Drops|0.1%
  Ketotifen Eye Drops|0.025%
  Carboxymethylcellulose Eye Drops|0.5%,1%
  Hypromellose Eye Drops|0.3%
  Sodium Hyaluronate Eye Drops|0.1%,0.18%,0.3%
  Tropicamide Eye Drops|1%
  Cyclopentolate Eye Drops|1%
  Atropine Eye Drops|1%
  Ciprofloxacin Ear Drops|0.3%
  Clotrimazole Ear Drops|1%
  Ofloxacin Ear Drops|0.3%
  Ear Wax Softener Drops|Standard
  Xylometazoline Nasal Drops|0.05%,0.1%
  Oxymetazoline Nasal Spray|0.025%,0.05%
  Saline Nasal Drops|0.65%,0.9%
  Mometasone Nasal Spray|50mcg
  Fluticasone Nasal Spray|27.5mcg,50mcg
  Azelastine Nasal Spray|0.1%
  Budesonide Nasal Spray|64mcg,100mcg
  Multivitamin Drops|Infant
  Vitamin D3 Drops|400IU,800IU
  Simethicone Drops|40mg/ml
  Paracetamol Drops|100mg/ml
DATA

build(DROPS, prefix: 'DRP', form: 'Drops', packs: %w[5ml 10ml 15ml 30ml],
      kind: KIND_MEDICINE, uom: UOM_BOTTLE)

# ---------- 7. INHALERS & NEBULIZER SOLUTIONS ----------
INHALERS = <<~DATA
  Salbutamol Inhaler|100mcg
  Levosalbutamol Inhaler|50mcg
  Ipratropium Inhaler|20mcg
  Budesonide Inhaler|100mcg,200mcg,400mcg
  Fluticasone Inhaler|50mcg,125mcg,250mcg
  Beclomethasone Inhaler|50mcg,100mcg,250mcg
  Budesonide + Formoterol Inhaler|160/4.5mcg,320/9mcg
  Salmeterol + Fluticasone Inhaler|25/50mcg,25/125mcg,25/250mcg
  Tiotropium Inhaler|18mcg
  Salbutamol Respules|2.5mg
  Ipratropium Respules|0.5mg
  Budesonide Respules|0.5mg,1mg
DATA

build(INHALERS, prefix: 'INH', form: 'Inhaler', packs: ['100 Doses', '200 Doses', '10 Respules', '20 Respules'],
      kind: KIND_MEDICINE, uom: UOM_PIECE)

# ---------- 8. VITAMINS & SUPPLEMENTS ----------
SUPPLEMENTS = <<~DATA
  Vitamin C|500mg,1000mg
  Vitamin D3|1000IU,2000IU,5000IU
  Vitamin B Complex|Standard,Forte
  Vitamin B12 Methylcobalamin|500mcg,1000mcg,1500mcg
  Zinc|20mg,50mg
  Calcium + Vitamin D3|500mg,600mg
  Magnesium|250mg,400mg
  Iron + Folic Acid|Standard,Forte
  Multivitamin + Minerals|Adult,Women,Men,50+
  Biotin|5000mcg,10000mcg
  Glucosamine + Chondroitin|500mg,1500mg
  Collagen Peptides|Standard
  Probiotic|1 Billion,5 Billion,10 Billion
  Melatonin|3mg,5mg,10mg
  Ashwagandha|300mg,500mg
  Turmeric Curcumin|500mg,1000mg
  Evening Primrose Oil|500mg,1000mg
  L-Arginine|500mg,1000mg
  Lutein|10mg,20mg
  Potassium Citrate|1080mg
DATA

build(SUPPLEMENTS, prefix: 'SUP', form: 'Supplement', packs: %w[30s 60s 90s 120s],
      kind: KIND_SUPPLEMENT, uom: UOM_BOTTLE)

# ---------- 9. MEDICAL SUPPLIES & DEVICES ----------
def add_supply(name, prefix = 'SPL')
  ITEMS << {
    sku: "#{prefix}-#{code(name)}",
    name: name,
    product_kind: KIND_SUPPLY,
    unit_of_measure: UOM_PIECE
  }
end

# Syringes & needles
%w[1ml 2ml 3ml 5ml 10ml 20ml 50ml].each do |s|
  ['Luer Lock', 'Luer Slip'].each { |t| add_supply("Disposable Syringe #{s} #{t} (Box of 100)") }
end
%w[18G 20G 21G 22G 23G 24G 25G 26G 27G 30G].each { |g| add_supply("Hypodermic Needle #{g} (Box of 100)") }
%w[14G 16G 18G 20G 22G 24G 26G].each { |g| add_supply("IV Cannula #{g}") }
['Insulin Syringe 0.5ml', 'Insulin Syringe 1ml', 'Insulin Pen Needle 4mm', 'Insulin Pen Needle 6mm',
 'Insulin Pen Needle 8mm', 'Butterfly Needle 21G', 'Butterfly Needle 23G', 'Butterfly Needle 25G',
 'IV Infusion Set', 'Blood Transfusion Set', 'Burette Set'].each { |n| add_supply(n) }

# Gloves & masks
%w[S M L XL].each do |s|
  %w[Latex Nitrile Vinyl].each { |t| add_supply("Examination Gloves #{t} #{s} (Box of 100)") }
end
%w[6 6.5 7 7.5 8 8.5].each { |s| add_supply("Sterile Surgical Gloves Size #{s}") }
['Surgical Face Mask 3-Ply (Box of 50)', 'N95 Respirator Mask', 'KN95 Mask', 'Face Shield',
 'Surgical Cap', 'Shoe Covers', 'Isolation Gown'].each { |n| add_supply(n) }

# Dressings & bandages
%w[50g 100g 200g 500g].each { |s| add_supply("Absorbent Cotton Roll #{s}") }
%w[2in 3in 4in 6in].each do |s|
  add_supply("Crepe Bandage #{s}")
  add_supply("Gauze Roll Bandage #{s}")
  add_supply("Elastic Adhesive Bandage #{s}")
end
['5x5cm', '7.5x7.5cm', '10x10cm'].each do |s|
  add_supply("Sterile Gauze Swab #{s} (Pack of 10)")
  add_supply("Non-Woven Swab #{s}")
  add_supply("Non-Adherent Dressing #{s}")
end
%w[0.5in 1in 2in 3in].each { |s| add_supply("Surgical Adhesive Tape #{s}") }
['Adhesive Bandage Strips (Box of 100)', 'Waterproof Plaster', 'Transparent Film Dressing',
 'Hydrocolloid Dressing', 'Foam Dressing', 'Wound Closure Strips', 'Triangular Bandage',
 'Eye Pad', 'Cotton Buds (Pack of 100)'].each { |n| add_supply(n) }

# Surgical items
%w[10 11 12 15 20 21 22 23 24].each { |n| add_supply("Surgical Blade No. #{n} (Box of 100)") }
%w[1-0 2-0 3-0 4-0 5-0 6-0].each do |s|
  add_supply("Silk Suture #{s}")
  add_supply("Nylon Suture #{s}")
  add_supply("Chromic Catgut Suture #{s}")
  add_supply("Vicryl Suture #{s}")
  add_supply("Prolene Suture #{s}")
end
%w[12Fr 14Fr 16Fr 18Fr 20Fr 22Fr].each do |s|
  add_supply("Foley Catheter #{s} 2-Way")
  add_supply("Foley Catheter #{s} 3-Way")
end
%w[6Fr 8Fr 10Fr 12Fr 14Fr 16Fr].each { |s| add_supply("Nasogastric Tube #{s}") }
%w[8Fr 10Fr 12Fr 14Fr 16Fr 18Fr].each { |s| add_supply("Suction Catheter #{s}") }
['Urine Collection Bag 2000ml', 'Urine Bag Pediatric', 'Colostomy Bag', 'Drainage Bag',
 'Surgical Scissors', 'Artery Forceps', 'Dressing Forceps', 'Needle Holder', 'Dressing Tray',
 'Kidney Tray', 'Suture Removal Kit'].each { |n| add_supply(n) }

# Diagnostics & monitoring
['Digital Thermometer', 'Infrared Forehead Thermometer', 'Mercury Free Thermometer', 'Ear Thermometer',
 'Blood Pressure Monitor Arm', 'Blood Pressure Monitor Wrist', 'Aneroid Sphygmomanometer',
 'Stethoscope Single Head', 'Stethoscope Dual Head', 'Pulse Oximeter', 'Glucometer',
 'Nebulizer Machine', 'Steam Inhaler', 'Peak Flow Meter', 'Weighing Scale Digital',
 'Weighing Scale Mechanical', 'Hot Water Bag', 'Ice Bag', 'Heating Pad', 'Oxygen Mask Adult',
 'Oxygen Mask Pediatric', 'Nasal Cannula', 'Ambu Bag Adult', 'Ambu Bag Pediatric',
 'Pregnancy Test Strip', 'Pregnancy Test Midstream', 'Ovulation Test Strip', 'Urine Test Strips 100s',
 'Urine Pregnancy Cassette', 'Dengue NS1 Test Kit', 'Malaria Rapid Test Kit', 'HIV Rapid Test Kit',
 'Hepatitis B Rapid Test Kit', 'Hepatitis C Rapid Test Kit', 'Typhoid Rapid Test Kit',
 'Covid-19 Antigen Test Kit'].each { |n| add_supply(n) }
%w[25s 50s 100s].each do |s|
  add_supply("Glucose Test Strips #{s}")
  add_supply("Lancets #{s}")
end
%w[50ml 100ml 250ml 500ml 1L].each do |s|
  add_supply("Surgical Spirit #{s}")
  add_supply("Povidone Iodine Solution 5% #{s}")
  add_supply("Povidone Iodine Solution 10% #{s}")
  add_supply("Hydrogen Peroxide 3% #{s}")
  add_supply("Hand Sanitizer #{s}")
  add_supply("Antiseptic Liquid #{s}")
  add_supply("Chlorhexidine Solution 0.5% #{s}")
end

# Orthopedic & support
%w[S M L XL XXL].each do |s|
  add_supply("Knee Support #{s}")
  add_supply("Ankle Support #{s}")
  add_supply("Wrist Splint #{s}")
  add_supply("Elbow Support #{s}")
  add_supply("Lumbar Belt #{s}")
  add_supply("Cervical Collar #{s}")
  add_supply("Arm Sling #{s}")
  add_supply("Compression Stockings #{s}")
  add_supply("Abdominal Binder #{s}")
end
['Walking Stick', 'Elbow Crutches', 'Underarm Crutches', 'Walker Foldable', 'Wheelchair Standard',
 'Commode Chair', 'Bed Pan', 'Urinal Male', 'Air Mattress', 'Cervical Pillow', 'Hot Cold Gel Pack',
 'Adult Diaper M (Pack of 10)', 'Adult Diaper L (Pack of 10)', 'Adult Diaper XL (Pack of 10)',
 'Underpad 60x90cm', 'Baby Diaper Newborn', 'Baby Diaper S', 'Baby Diaper M', 'Baby Diaper L',
 'Condoms (Pack of 3)', 'Condoms (Pack of 12)', 'Sanitary Pad Regular', 'Sanitary Pad Large',
 'Sanitary Pad Overnight', 'Panty Liners'].each { |n| add_supply(n) }

# ---------- Create records ----------
unique_items = ITEMS.uniq { |i| i[:sku] }
duplicates = ITEMS.size - unique_items.size

puts "Preparing #{unique_items.size} items..."
puts "WARNING: #{duplicates} duplicate SKUs skipped" if duplicates.positive?

created = 0
unique_items.each do |data|
  item = Item.find_or_create_by!(sku: data[:sku]) do |i|
    i.name = data[:name]
    i.product_kind = data[:product_kind]
    i.unit_of_measure = data[:unit_of_measure]
    i.valuation_method = :fifo
    i.status = :active
  end
  created += 1 if item.previously_new_record?
end

puts "Done. Newly created: #{created}, total in file: #{unique_items.size}"