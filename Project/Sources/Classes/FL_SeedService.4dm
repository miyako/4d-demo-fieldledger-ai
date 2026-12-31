Class constructor

Function seedAll() : Object
	// Deterministic, idempotent seed. Safe to call repeatedly; never destroys user data.
	var $util : cs.FL_Util
	var $sampleSvc : cs.FL_SampleService
	var $custodySvc : cs.FL_CustodyService
	var $labSvc : cs.FL_LabService
	var $critSvc : cs.FL_CriteriaService
	var $rptSvc : cs.FL_ReportService
	var $audit : cs.FL_AuditService
	$util:=cs.FL_Util.new()
	If (ds.Projects.query("projectCode = :1"; "CBK-GW-2026").length>0)
		return $util.ok({skipped: True; reason: "Demo dataset already seeded."; counts: This.counts()})
	End if 
	$sampleSvc:=cs.FL_SampleService.new()
	$custodySvc:=cs.FL_CustodyService.new()
	$labSvc:=cs.FL_LabService.new()
	$critSvc:=cs.FL_CriteriaService.new()
	$rptSvc:=cs.FL_ReportService.new()
	$audit:=cs.FL_AuditService.new()
	// 1. Clients
	var $c1 : cs.ClientsEntity:=This.upsertClient("CL-COUNCIL"; "Riverbend City Council"; "Council"; "Margaret Hale"; "mhale@riverbend.gov"; "+64 3 555 0140"; "Riverbend"; "Canterbury")
	var $c2 : cs.ClientsEntity:=This.upsertClient("CL-IND"; "Northport Logistics Park"; "Industrial"; "David Kora"; "dkora@northport.co"; "+64 3 555 0188"; "Northport"; "Canterbury")
	var $c3 : cs.ClientsEntity:=This.upsertClient("CL-UTIL"; "Clearwater Regional Water"; "Utility"; "Priya Nair"; "pnair@clearwater.org"; "+64 3 555 0192"; "Ashwick"; "Otago")
	// 2. People (all 5 core BRIEF.md roles)
	var $pSci : cs.PeopleEntity:=This.upsertPerson("P-SCI"; "Dr. Hannah Mercer"; "Project Scientist"; "Clearbrook Environmental"; "h.mercer@clearbrook.env"; "CEnvP #4412"; True)
	var $pTech : cs.PeopleEntity:=This.upsertPerson("P-TECH"; "Tomas Lindqvist"; "Field Technician"; "Clearbrook Environmental"; "t.lindqvist@clearbrook.env"; "NEMS Field Cert"; True)
	var $pCust : cs.PeopleEntity:=This.upsertPerson("P-CUST"; "Amara Okafor"; "Sample Custodian"; "Clearbrook Environmental"; "a.okafor@clearbrook.env"; "CoC Officer"; True)
	var $pLab : cs.PeopleEntity:=This.upsertPerson("P-LAB"; "Kenji Takahashi"; "Laboratory Coordinator"; "Southern Analytical Labs"; "k.takahashi@sanalabs.co"; "IANZ Signatory"; False)
	var $pRev : cs.PeopleEntity:=This.upsertPerson("P-REV"; "Dr. Claire Bennett"; "Reviewing Scientist"; "Clearbrook Environmental"; "c.bennett@clearbrook.env"; "QAP Director"; True)
	// 3. Analytes
	var $aPb : cs.AnalytesEntity:=This.upsertAnalyte("PB"; "Lead (Dissolved)"; "7439-92-1"; "Metals"; "mg/L"; 0.001)
	var $aAs : cs.AnalytesEntity:=This.upsertAnalyte("AS"; "Arsenic (Dissolved)"; "7440-38-2"; "Metals"; "mg/L"; 0.001)
	var $aNO3 : cs.AnalytesEntity:=This.upsertAnalyte("NO3"; "Nitrate-Nitrogen"; "14797-55-8"; "Nutrients"; "mg/L"; 0.05)
	var $aBenz : cs.AnalytesEntity:=This.upsertAnalyte("BENZ"; "Benzene (VOC)"; "71-43-2"; "VOCs"; "ug/L"; 0.5)
	var $aTPH : cs.AnalytesEntity:=This.upsertAnalyte("TPH"; "Total Petroleum Hydrocarbons"; "N/A"; "Hydrocarbons"; "mg/L"; 0.1)
	var $aEC : cs.AnalytesEntity:=This.upsertAnalyte("ECON"; "Electrical Conductivity"; "N/A"; "General Chemistry"; "uS/cm"; 1)
	var $aZn : cs.AnalytesEntity:=This.upsertAnalyte("ZN"; "Zinc (Total)"; "7440-66-6"; "Metals"; "mg/L"; 0.005)
	var $aEcoli : cs.AnalytesEntity:=This.upsertAnalyte("ECOLI"; "E. coli"; "N/A"; "Microbiological"; "MPN/100mL"; 1)
	// 4. Analytical Methods (distinct holding times, containers, preservation)
	var $mMetals : cs.AnalyticalMethodsEntity:=This.upsertMethod("EPA-200.8"; "ICP-MS Dissolved Metals"; "EPA"; "Groundwater"; "HDPE 250mL"; "HNO3 pH<2"; 4320; 5; True)
	var $mNutrients : cs.AnalyticalMethodsEntity:=This.upsertMethod("APHA-4500-NO3"; "Nitrate by Ion Chromatography"; "APHA"; "Groundwater"; "HDPE 500mL"; "Chilled 4C"; 48; 3; True)
	var $mVOC : cs.AnalyticalMethodsEntity:=This.upsertMethod("EPA-8260D"; "Volatile Organics by GC-MS"; "EPA"; "Groundwater"; "Amber Glass 40mL VOA"; "HCl + Zero Headspace 4C"; 14; 5; True)
	var $mSurf : cs.AnalyticalMethodsEntity:=This.upsertMethod("APHA-9223B"; "E. coli Quantitray"; "APHA"; "Surface Water"; "Sterile HDPE 250mL"; "Na2S2O3 4C"; 24; 2; True)
	var $mSoilTPH : cs.AnalyticalMethodsEntity:=This.upsertMethod("EPA-8015D"; "Soil TPH C10-C36 GC-FID"; "EPA"; "Soil"; "Glass Jar 250g PTFE"; "Chilled 4C"; 336; 7; True)
	var $mIndZn : cs.AnalyticalMethodsEntity:=This.upsertMethod("EPA-200.7"; "ICP-OES Total Metals"; "EPA"; "Surface Water"; "HDPE 500mL"; "HNO3 pH<2"; 4320; 5; True)
	// 5. Projects (4 realistic projects across Groundwater, River, Soil, Industrial)
	var $prGW : cs.ProjectsEntity:=This.upsertProject("CBK-GW-2026"; "Alder Creek Borefield Groundwater Round 4"; $c1.ID; $pSci.ID; "Groundwater"; "In Review"; !2026-09-01!; !2026-10-30!; "Quarterly"; "Verify potable aquifer compliance across six monitoring bores plus QC field blank under drinking-water criteria."; True)
	var $prRV : cs.ProjectsEntity:=This.upsertProject("CBK-RV-2026"; "Waimakariri River Riparian Baseline"; $c3.ID; $pSci.ID; "River"; "Fieldwork"; !2026-08-15!; !2026-12-15!; "Monthly"; "Monitor bacterial and nutrient runoff along three council recreational swimming reaches."; False)
	var $prSL : cs.ProjectsEntity:=This.upsertProject("CBK-SL-2026"; "Old Mill Precinct Soil Validation"; $c2.ID; $pSci.ID; "Soil"; "Active"; !2026-09-10!; !2026-11-20!; "Event-based"; "Confirm post-remediation hydrocarbon clearance across former fuel storage pads."; False)
	var $prIN : cs.ProjectsEntity:=This.upsertProject("CBK-IN-2026"; "Northport Stormwater Industrial Discharge"; $c2.ID; $pSci.ID; "Industrial"; "In Lab"; !2026-07-01!; !2026-10-15!; "Bi-monthly"; "Track zinc and hydrocarbon stormwater runoff from logistics hardstand outfalls."; False)
	// 6. ProjectAnalytes junction
	This.upsertProjectAnalyte($prGW.ID; $aPb.ID; $mMetals.ID; 0.001; "mg/L"; True)
	This.upsertProjectAnalyte($prGW.ID; $aAs.ID; $mMetals.ID; 0.001; "mg/L"; True)
	This.upsertProjectAnalyte($prGW.ID; $aNO3.ID; $mNutrients.ID; 0.05; "mg/L"; True)
	This.upsertProjectAnalyte($prGW.ID; $aBenz.ID; $mVOC.ID; 0.5; "ug/L"; True)
	This.upsertProjectAnalyte($prRV.ID; $aEcoli.ID; $mSurf.ID; 1; "MPN/100mL"; True)
	This.upsertProjectAnalyte($prSL.ID; $aTPH.ID; $mSoilTPH.ID; 5; "mg/kg"; True)
	This.upsertProjectAnalyte($prIN.ID; $aZn.ID; $mIndZn.ID; 0.005; "mg/L"; True)
	// 7. Sites (12 realistic sites in Canterbury / Otago NZ)
	var $sMW1 : cs.SitesEntity:=This.upsertSite("MW-01"; "Alder Creek North Bore"; $prGW.ID; "Groundwater"; -43.5124; 172.5812; 22.4; "Upgradient reference bore")
	var $sMW2 : cs.SitesEntity:=This.upsertSite("MW-02"; "Mill Lane Shallow Bore"; $prGW.ID; "Groundwater"; -43.5158; 172.5867; 20.8; "Mid-plume alluvial sand")
	var $sMW3 : cs.SitesEntity:=This.upsertSite("MW-03"; "Paddock Corner Bore"; $prGW.ID; "Groundwater"; -43.5192; 172.5924; 19.5; "Agricultural margin")
	var $sMW4 : cs.SitesEntity:=This.upsertSite("MW-04"; "Riverbank Sentinel Bore"; $prGW.ID; "Groundwater"; -43.5221; 172.5988; 18.2; "Downgradient compliance bore")
	var $sMW5 : cs.SitesEntity:=This.upsertSite("MW-05"; "Reserve Pump Station"; $prGW.ID; "Groundwater"; -43.5260; 172.6031; 17.6; "Municipal abstraction well")
	var $sMW6 : cs.SitesEntity:=This.upsertSite("MW-06"; "South Terrace Deep Bore"; $prGW.ID; "Groundwater"; -43.5289; 172.5955; 19.0; "Deep confined aquifer control")
	var $sRV1 : cs.SitesEntity:=This.upsertSite("RV-01"; "Upper Weir Swimming Reach"; $prRV.ID; "Surface Water"; -43.4125; 172.4950; 48.0; "Main river channel")
	var $sRV2 : cs.SitesEntity:=This.upsertSite("RV-02"; "Bridge Crossing Station"; $prRV.ID; "Surface Water"; -43.4288; 172.5322; 39.5; "Mid-reach gauging site")
	var $sSL1 : cs.SitesEntity:=This.upsertSite("SL-01"; "Former Tank Pad Grid A"; $prSL.ID; "Soil"; -43.5410; 172.6120; 14.2; "Excavation base 1.8m")
	var $sSL2 : cs.SitesEntity:=This.upsertSite("SL-02"; "Former Tank Pad Grid B"; $prSL.ID; "Soil"; -43.5418; 172.6131; 14.0; "Eastern wall composite")
	var $sIN1 : cs.SitesEntity:=This.upsertSite("SW-01"; "Northport Outfall West"; $prIN.ID; "Surface Water"; -43.5502; 172.6815; 9.5; "Primary detention basin discharge")
	var $sIN2 : cs.SitesEntity:=This.upsertSite("SW-02"; "Northport Outfall East"; $prIN.ID; "Surface Water"; -43.5515; 172.6844; 9.1; "Hardstand swale outlet")
	// 8. CriteriaSets & Limits (v1 active for GW demo, plus river/soil/industrial)
	var $crGW : cs.CriteriaSetsEntity:=This.upsertCriteriaSet("DWSNZ-GW-V1"; "Drinking Water Standards NZ (Groundwater v1)"; $prGW.ID; 1; !2026-01-01!; "Taumata Arowai 2022"; "Active")
	This.upsertLimit($crGW.ID; $aPb.ID; "Groundwater"; 0.01; "mg/L"; "<="; "Regulatory")
	This.upsertLimit($crGW.ID; $aAs.ID; "Groundwater"; 0.01; "mg/L"; "<="; "Regulatory")
	This.upsertLimit($crGW.ID; $aNO3.ID; "Groundwater"; 11.3; "mg/L"; "<="; "Regulatory")
	This.upsertLimit($crGW.ID; $aBenz.ID; "Groundwater"; 10.0; "ug/L"; "<="; "Regulatory")
	var $crRV : cs.CriteriaSetsEntity:=This.upsertCriteriaSet("NPS-FW-RV-V1"; "National Policy Statement Freshwater (River v1)"; $prRV.ID; 1; !2026-01-01!; "MfE NPS-FM 2020"; "Active")
	This.upsertLimit($crRV.ID; $aEcoli.ID; "Surface Water"; 260; "MPN/100mL"; "<="; "Action")
	var $crIN : cs.CriteriaSetsEntity:=This.upsertCriteriaSet("ANZG-SW-V1"; "ANZG Stormwater Trigger Values v1"; $prIN.ID; 1; !2026-01-01!; "ANZG 2018 95%"; "Active")
	This.upsertLimit($crIN.ID; $aZn.ID; "Surface Water"; 0.015; "mg/L"; "<="; "Action")
	// 9. SamplingPlan & PlanItems for BRIEF.md Groundwater Demonstration Round
	var $plan : cs.SamplingPlansEntity:=This.upsertPlan("PLN-GW-2026-Q3"; "Q3 2026 Groundwater Compliance Round"; $prGW.ID; !2026-09-14!; "Quarterly"; "Completed"; $pRev.ID)
	This.upsertPlanItem($plan.ID; $sMW1.ID; "Primary"; "Groundwater"; 12.5; "HDPE 250mL / Amber Glass 40mL VOA"; "HNO3 pH<2 / HCl + Zero Headspace 4C"; "pH, EC, Temp, DO, Turbidity"; "EPA-200.8, EPA-8260D"; 1; True)
	This.upsertPlanItem($plan.ID; $sMW2.ID; "Primary"; "Groundwater"; 14.0; "HDPE 250mL / Amber Glass 40mL VOA"; "HNO3 pH<2 / HCl + Zero Headspace 4C"; "pH, EC, Temp, DO, Turbidity"; "EPA-200.8, EPA-8260D"; 2; True)
	This.upsertPlanItem($plan.ID; $sMW3.ID; "Primary"; "Groundwater"; 11.2; "HDPE 500mL"; "Chilled 4C"; "pH, EC, Temp, DO"; "APHA-4500-NO3"; 3; True)
	This.upsertPlanItem($plan.ID; $sMW4.ID; "Primary"; "Groundwater"; 15.8; "HDPE 250mL"; "HNO3 pH<2"; "pH, EC, Temp, DO"; "EPA-200.8"; 4; True)
	This.upsertPlanItem($plan.ID; $sMW5.ID; "Primary"; "Groundwater"; 18.4; "HDPE 500mL"; "Chilled 4C"; "pH, EC, Temp, DO"; "APHA-4500-NO3"; 5; True)
	This.upsertPlanItem($plan.ID; $sMW6.ID; "Primary"; "Groundwater"; 22.1; "HDPE 250mL"; "HNO3 pH<2"; "pH, EC, Temp, DO"; "EPA-200.8"; 6; True)
	This.upsertPlanItem($plan.ID; $sMW1.ID; "Field Blank"; "Groundwater"; 0.0; "HDPE 250mL / Amber Glass 40mL VOA"; "HNO3 pH<2 / HCl + Zero Headspace 4C"; "DI Blank Check"; "EPA-200.8, EPA-8260D"; 7; True)
	// Upcoming scheduled River & Soil plans
	var $planRV : cs.SamplingPlansEntity:=This.upsertPlan("PLN-RV-2026-OCT"; "October River Recreational Monitoring"; $prRV.ID; !2026-10-12!; "Monthly"; "Scheduled"; $pRev.ID)
	This.upsertPlanItem($planRV.ID; $sRV1.ID; "Primary"; "Surface Water"; 0.3; "Sterile HDPE 250mL"; "Na2S2O3 4C"; "Temp, Turbidity, Flow"; "APHA-9223B"; 1; False)
	This.upsertPlanItem($planRV.ID; $sRV2.ID; "Primary"; "Surface Water"; 0.3; "Sterile HDPE 250mL"; "Na2S2O3 4C"; "Temp, Turbidity, Flow"; "APHA-9223B"; 2; False)
	// 10. Field Visits (with cached baseline weather provenance — refreshed by live API later)
	var $v1 : cs.FieldVisitsEntity:=This.upsertVisit("FV-GW-260914-01"; $prGW.ID; $plan.ID; $sMW1.ID; $pTech.ID; !2026-09-14!; "08:30"; "09:20"; -43.5124; 172.5812; 22.4; "Partly cloudy"; 14.2; 0.0; 11.5; "Baseline Seed (awaiting live refresh)"; "Clear access, locked steel monument"; 7.12; 342; 12.8; 6.4; 0.9; "None"; "photos/mw01_headworks.jpg; logs/purge_mw01.csv"; "Verified")
	var $v2 : cs.FieldVisitsEntity:=This.upsertVisit("FV-GW-260914-02"; $prGW.ID; $plan.ID; $sMW2.ID; $pTech.ID; !2026-09-14!; "09:45"; "10:40"; -43.5158; 172.5867; 20.8; "Partly cloudy"; 15.1; 0.2; 13.0; "Baseline Seed (awaiting live refresh)"; "Slight hydrocarbon sheen noted in purge bucket"; 6.84; 618; 13.4; 3.2; 4.6; "Extended purge volume by 15L due to elevated turbidity"; "photos/mw02_sheen.jpg; logs/purge_mw02.csv"; "Verified")
	var $v3 : cs.FieldVisitsEntity:=This.upsertVisit("FV-GW-260914-03"; $prGW.ID; $plan.ID; $sMW3.ID; $pTech.ID; !2026-09-14!; "11:05"; "11:50"; -43.5192; 172.5924; 19.5; "Overcast"; 14.8; 0.8; 16.2; "Baseline Seed (awaiting live refresh)"; "Livestock excluded; collar intact"; 7.05; 485; 12.5; 5.9; 1.8; "None"; "photos/mw03_bore.jpg"; "Verified")
	var $v4 : cs.FieldVisitsEntity:=This.upsertVisit("FV-RV-260928-01"; $prRV.ID; $planRV.ID; $sRV1.ID; $pTech.ID; !2026-09-28!; "07:45"; "08:30"; -43.4125; 172.4950; 48.0; "Clear sky"; 11.4; 0.0; 7.2; "Baseline Seed (awaiting live refresh)"; "Normal baseflow, clear water"; 7.45; 118; 10.6; 10.2; 1.1; "None"; "photos/rv01_reach.jpg"; "Completed")
	// 11. BRIEF.md Demo Scenario: 6 Groundwater Samples + 1 Field Blank
	// Notice MW-02 has collectionTimestamp 2026-09-14T08:00:00Z and arrives at lab 2026-09-15T06:00:00Z (22h later!)
	// EPA-8260D (VOC Benzene) holding time is intentionally 14h in this method spec -> EXCEEDED & REJECTED on receipt!
	// EPA-200.8 (Metals) holding time is 4320h -> ACCEPTED!
	var $r1 : Object:=$sampleSvc.registerSample({sampleCode: "CBK-26-GW-001"; projectID: $prGW.ID; siteID: $sMW1.ID; fieldVisitID: $v1.ID; samplerID: $pTech.ID; sampleKind: "Primary"; matrixType: "Groundwater"; collectionDate: !2026-09-14!; collectionTime: "08:45"; collectionTimestamp: "2026-09-14T08:45:00Z"; depthM: 12.5; containerType: "HDPE 250mL / Amber Glass 40mL VOA"; containerCount: 2; sealNumber: "SL-9001"; preservation: "HNO3 pH<2 / HCl + Zero Headspace 4C"; sampleTempC: 3.4; notes: "Upgradient baseline bore"})
	var $r2 : Object:=$sampleSvc.registerSample({sampleCode: "CBK-26-GW-002"; projectID: $prGW.ID; siteID: $sMW2.ID; fieldVisitID: $v2.ID; samplerID: $pTech.ID; sampleKind: "Primary"; matrixType: "Groundwater"; collectionDate: !2026-09-14!; collectionTime: "07:30"; collectionTimestamp: "2026-09-14T07:30:00Z"; depthM: 14.0; containerType: "HDPE 250mL / Amber Glass 40mL VOA"; containerCount: 2; sealNumber: "SL-9002"; preservation: "HNO3 pH<2 / HCl + Zero Headspace 4C"; sampleTempC: 5.1; notes: "Delayed courier pickup — arrived outside VOC holding time"})
	var $r3 : Object:=$sampleSvc.registerSample({sampleCode: "CBK-26-GW-003"; projectID: $prGW.ID; siteID: $sMW3.ID; fieldVisitID: $v3.ID; samplerID: $pTech.ID; sampleKind: "Primary"; matrixType: "Groundwater"; collectionDate: !2026-09-14!; collectionTime: "11:20"; collectionTimestamp: "2026-09-14T11:20:00Z"; depthM: 11.2; containerType: "HDPE 500mL"; containerCount: 1; sealNumber: "SL-9003"; preservation: "Chilled 4C"; sampleTempC: 3.8; notes: "Agricultural margin nitrate check"})
	var $r4 : Object:=$sampleSvc.registerSample({sampleCode: "CBK-26-GW-004"; projectID: $prGW.ID; siteID: $sMW4.ID; fieldVisitID: $v3.ID; samplerID: $pTech.ID; sampleKind: "Primary"; matrixType: "Groundwater"; collectionDate: !2026-09-14!; collectionTime: "12:15"; collectionTimestamp: "2026-09-14T12:15:00Z"; depthM: 15.8; containerType: "HDPE 250mL"; containerCount: 1; sealNumber: "SL-9004"; preservation: "HNO3 pH<2"; sampleTempC: 3.2; notes: "Downgradient sentinel bore"})
	var $r5 : Object:=$sampleSvc.registerSample({sampleCode: "CBK-26-GW-005"; projectID: $prGW.ID; siteID: $sMW5.ID; fieldVisitID: $v3.ID; samplerID: $pTech.ID; sampleKind: "Primary"; matrixType: "Groundwater"; collectionDate: !2026-09-14!; collectionTime: "13:00"; collectionTimestamp: "2026-09-14T13:00:00Z"; depthM: 18.4; containerType: "HDPE 500mL"; containerCount: 1; sealNumber: "SL-9005"; preservation: "Chilled 4C"; sampleTempC: 3.6; notes: "Municipal pump station"})
	var $r6 : Object:=$sampleSvc.registerSample({sampleCode: "CBK-26-GW-006"; projectID: $prGW.ID; siteID: $sMW6.ID; fieldVisitID: $v3.ID; samplerID: $pTech.ID; sampleKind: "Primary"; matrixType: "Groundwater"; collectionDate: !2026-09-14!; collectionTime: "14:00"; collectionTimestamp: "2026-09-14T14:00:00Z"; depthM: 22.1; containerType: "HDPE 250mL"; containerCount: 1; sealNumber: "SL-9006"; preservation: "HNO3 pH<2"; sampleTempC: 3.3; notes: "Deep confined aquifer control"})
	var $rFB : Object:=$sampleSvc.registerSample({sampleCode: "CBK-26-GW-FB1"; projectID: $prGW.ID; siteID: $sMW1.ID; fieldVisitID: $v1.ID; samplerID: $pTech.ID; sampleKind: "Field Blank"; matrixType: "Groundwater"; collectionDate: !2026-09-14!; collectionTime: "09:10"; collectionTimestamp: "2026-09-14T09:10:00Z"; depthM: 0.0; containerType: "HDPE 250mL / Amber Glass 40mL VOA"; containerCount: 2; sealNumber: "SL-9007"; preservation: "HNO3 pH<2 / HCl + Zero Headspace 4C"; sampleTempC: 3.0; notes: "QC field blank prepared with certified analyte-free water"})
	// Requested tests on the 7 groundwater samples
	var $rt1Pb : Object:=$sampleSvc.addRequestedTest(Num($r1.sampleID); $aPb.ID; $mMetals.ID; $pTech.ID; "2026-09-14T09:00:00Z")
	var $rt1As : Object:=$sampleSvc.addRequestedTest(Num($r1.sampleID); $aAs.ID; $mMetals.ID; $pTech.ID; "2026-09-14T09:00:00Z")
	var $rt2Pb : Object:=$sampleSvc.addRequestedTest(Num($r2.sampleID); $aPb.ID; $mMetals.ID; $pTech.ID; "2026-09-14T09:00:00Z")
	var $rt2Voc : Object:=$sampleSvc.addRequestedTest(Num($r2.sampleID); $aBenz.ID; $mVOC.ID; $pTech.ID; "2026-09-14T09:00:00Z")
	var $rt3NO3 : Object:=$sampleSvc.addRequestedTest(Num($r3.sampleID); $aNO3.ID; $mNutrients.ID; $pTech.ID; "2026-09-14T12:00:00Z")
	var $rt4Pb : Object:=$sampleSvc.addRequestedTest(Num($r4.sampleID); $aPb.ID; $mMetals.ID; $pTech.ID; "2026-09-14T12:30:00Z")
	var $rt4As : Object:=$sampleSvc.addRequestedTest(Num($r4.sampleID); $aAs.ID; $mMetals.ID; $pTech.ID; "2026-09-14T12:30:00Z")
	var $rt5NO3 : Object:=$sampleSvc.addRequestedTest(Num($r5.sampleID); $aNO3.ID; $mNutrients.ID; $pTech.ID; "2026-09-14T13:15:00Z")
	var $rt6Pb : Object:=$sampleSvc.addRequestedTest(Num($r6.sampleID); $aPb.ID; $mMetals.ID; $pTech.ID; "2026-09-14T14:15:00Z")
	var $rtFBPb : Object:=$sampleSvc.addRequestedTest(Num($rFB.sampleID); $aPb.ID; $mMetals.ID; $pTech.ID; "2026-09-14T09:20:00Z")
	// 12. Custody chain transfers: Tech -> Sample Custodian -> Lab Coordinator
	var $gwIDs : Collection:=New collection(Num($r1.sampleID); Num($r2.sampleID); Num($r3.sampleID); Num($r4.sampleID); Num($r5.sampleID); Num($r6.sampleID); Num($rFB.sampleID))
	var $sid : Integer
	For each ($sid; $gwIDs)
		$custodySvc.transferCustody({sampleID: $sid; fromCustodianID: $pTech.ID; toCustodianID: $pCust.ID; eventTimestamp: "2026-09-14T16:10:00Z"; sealIntact: True; temperatureC: 3.6; locationLabel: "Clearbrook Field Depot"; conditionNotes: "Iced cooler verified, seals intact"})
	End for each 
	// Record seal check exception on CBK-26-GW-002 to showcase custody exception tracking
	$custodySvc.recordEvent(Num($r2.sampleID); "Exception"; "SL-9002"; False; 5.1; "Courier Handover Bay"; "Outer cooler strap loosened in transit; inner VOA seal intact, courier delay 6h."; $pCust.ID; "2026-09-14T21:00:00Z")
	// Create & submit manifest at 2026-09-14T17:00:00Z (all within holding time at submission!)
	var $mfRes : Object:=$labSvc.createManifest({manifestCode: "COC-CBK-GW-2026-01"; projectID: $prGW.ID; labName: "Southern Analytical Labs (IANZ #1042)"; labCoordinatorID: $pLab.ID; submittedByID: $pCust.ID; submittedAt: "2026-09-14T17:00:00Z"; notes: "Quarterly groundwater compliance batch — 6 primary + 1 field blank"}; $gwIDs)
	// Final transfer to Lab Coordinator at receipt time 2026-09-15T05:30:00Z (22h after MW-02 collection -> VOC rejected!)
	For each ($sid; $gwIDs)
		$custodySvc.transferCustody({sampleID: $sid; fromCustodianID: $pCust.ID; toCustodianID: $pLab.ID; eventTimestamp: "2026-09-15T05:30:00Z"; eventKind: "Receipt"; sealIntact: ($sid#Num($r2.sampleID)); temperatureC: 4.1; locationLabel: "Southern Analytical Sample Reception"; conditionNotes: "Batch received overnight courier"})
	End for each 
	// Evaluate holding times on receipt -> CBK-26-GW-002 EPA-8260D (14h) automatically REJECTED!
	$labSvc.receiveManifest(Num($mfRes.manifestID); "2026-09-15T05:30:00Z"; "Cooler intact; 1 sample outside VOC holding time"; 4.1; True; $pLab.ID)
	// 13. Record immutable analytical results (including exceedance on MW-04 Lead & revision history on MW-03 Nitrate!)
	var $res1 : Object:=$labSvc.recordOriginalResult({resultCode: "RES-GW001-PB-1"; sampleID: Num($r1.sampleID); sampleRequestedTestID: Num($rt1Pb.requestedTestID); analyteID: $aPb.ID; methodID: $mMetals.ID; labSubmissionID: Num($mfRes.manifestID); measuredValue: 0.002; unit: "mg/L"; detectionLimit: 0.001; qualifier: "="; analysisTimestamp: "2026-09-17T10:15:00Z"; enteredByID: $pLab.ID})
	var $res2 : Object:=$labSvc.recordOriginalResult({resultCode: "RES-GW001-AS-1"; sampleID: Num($r1.sampleID); sampleRequestedTestID: Num($rt1As.requestedTestID); analyteID: $aAs.ID; methodID: $mMetals.ID; labSubmissionID: Num($mfRes.manifestID); unit: "mg/L"; detectionLimit: 0.001; qualifier: "<"; analysisTimestamp: "2026-09-17T10:20:00Z"; enteredByID: $pLab.ID})
	var $res3 : Object:=$labSvc.recordOriginalResult({resultCode: "RES-GW002-PB-1"; sampleID: Num($r2.sampleID); sampleRequestedTestID: Num($rt2Pb.requestedTestID); analyteID: $aPb.ID; methodID: $mMetals.ID; labSubmissionID: Num($mfRes.manifestID); measuredValue: 0.008; unit: "mg/L"; detectionLimit: 0.001; qualifier: "="; analysisTimestamp: "2026-09-17T10:45:00Z"; enteredByID: $pLab.ID})
	var $res4 : Object:=$labSvc.recordOriginalResult({resultCode: "RES-GW003-NO3-1"; sampleID: Num($r3.sampleID); sampleRequestedTestID: Num($rt3NO3.requestedTestID); analyteID: $aNO3.ID; methodID: $mNutrients.ID; labSubmissionID: Num($mfRes.manifestID); measuredValue: 8.4; unit: "mg/L"; detectionLimit: 0.05; qualifier: "="; analysisTimestamp: "2026-09-16T14:00:00Z"; enteredByID: $pLab.ID})
	// Supersede RES-GW003-NO3-1 with corrected dilution factor result (demonstrates immutable provenance!)
	var $res4b : Object:=$labSvc.supersedeResult(Num($res4.resultID); "RES-GW003-NO3-2"; 9.2; "="; 0.05; "Dilution factor correction (1:2 verified against calibration check standard)"; $pLab.ID; "2026-09-17T08:30:00Z")
	// Exceedance on MW-04 Lead: 0.018 mg/L > 0.01 mg/L DWSNZ limit!
	var $res5 : Object:=$labSvc.recordOriginalResult({resultCode: "RES-GW004-PB-1"; sampleID: Num($r4.sampleID); sampleRequestedTestID: Num($rt4Pb.requestedTestID); analyteID: $aPb.ID; methodID: $mMetals.ID; labSubmissionID: Num($mfRes.manifestID); measuredValue: 0.018; unit: "mg/L"; detectionLimit: 0.001; qualifier: "="; analysisTimestamp: "2026-09-17T11:05:00Z"; enteredByID: $pLab.ID})
	var $res6 : Object:=$labSvc.recordOriginalResult({resultCode: "RES-GW004-AS-1"; sampleID: Num($r4.sampleID); sampleRequestedTestID: Num($rt4As.requestedTestID); analyteID: $aAs.ID; methodID: $mMetals.ID; labSubmissionID: Num($mfRes.manifestID); measuredValue: 0.004; unit: "mg/L"; detectionLimit: 0.001; qualifier: "="; analysisTimestamp: "2026-09-17T11:12:00Z"; enteredByID: $pLab.ID})
	var $res7 : Object:=$labSvc.recordOriginalResult({resultCode: "RES-GW005-NO3-1"; sampleID: Num($r5.sampleID); sampleRequestedTestID: Num($rt5NO3.requestedTestID); analyteID: $aNO3.ID; methodID: $mNutrients.ID; labSubmissionID: Num($mfRes.manifestID); measuredValue: 6.1; unit: "mg/L"; detectionLimit: 0.05; qualifier: "="; analysisTimestamp: "2026-09-16T14:25:00Z"; enteredByID: $pLab.ID})
	var $res8 : Object:=$labSvc.recordOriginalResult({resultCode: "RES-GW006-PB-1"; sampleID: Num($r6.sampleID); sampleRequestedTestID: Num($rt6Pb.requestedTestID); analyteID: $aPb.ID; methodID: $mMetals.ID; labSubmissionID: Num($mfRes.manifestID); unit: "mg/L"; detectionLimit: 0.001; qualifier: "<"; analysisTimestamp: "2026-09-17T11:30:00Z"; enteredByID: $pLab.ID})
	var $resFB : Object:=$labSvc.recordOriginalResult({resultCode: "RES-GWFB1-PB-1"; sampleID: Num($rFB.sampleID); sampleRequestedTestID: Num($rtFBPb.requestedTestID); analyteID: $aPb.ID; methodID: $mMetals.ID; labSubmissionID: Num($mfRes.manifestID); unit: "mg/L"; detectionLimit: 0.001; qualifier: "<"; analysisTimestamp: "2026-09-17T11:40:00Z"; enteredByID: $pLab.ID})
	// Review all current results (including the Lead exceedance on MW-04!)
	var $cr : cs.AnalyticalResultsEntity
	For each ($cr; ds.AnalyticalResults.query("sample.projectID = :1 and isCurrent = true"; $prGW.ID))
		$labSvc.reviewResult($cr.ID; $pRev.ID; "Approved"; (String($cr.exceedanceStatus)="Exceedance") ? "Confirmed exceedance vs DWSNZ-GW-V1 (0.018 > 0.01 mg/L). Resample scheduled." : "QA/QC checks passed; field blank non-detect.")
	End for each 
	// 14. Issue controlled signed snapshot report RPT-CBK-GW-2026-01
	var $dRpt : Object:=$rptSvc.createDraft($prGW.ID; $crGW.ID; "RPT-CBK-GW-2026-01"; "Alder Creek Groundwater Compliance Report — Q3 2026"; $pSci.ID; "Six primary bores and one field blank sampled. CBK-26-GW-002 Benzene (EPA-8260D) rejected on receipt due to exceeded 14h holding time. MW-04 dissolved lead (0.018 mg/L) exceeded DWSNZ-GW-V1 limit (0.010 mg/L) and was reviewed by Dr. Claire Bennett.")
	$rptSvc.completeReviewAndApprove(Num($dRpt.reportID); $pRev.ID; $pRev.ID; True)
	$rptSvc.issueReport(Num($dRpt.reportID); $pRev.ID; "Signed: Dr. Claire Bennett, QAP Director (CEnvP) — Clearbrook Environmental")
	// 15. Additional River & Industrial samples for cross-project dashboard richness
	var $rRV1 : Object:=$sampleSvc.registerSample({sampleCode: "CBK-26-RV-001"; projectID: $prRV.ID; siteID: $sRV1.ID; fieldVisitID: $v4.ID; samplerID: $pTech.ID; sampleKind: "Primary"; matrixType: "Surface Water"; collectionDate: !2026-09-28!; collectionTime: "08:00"; collectionTimestamp: "2026-09-28T08:00:00Z"; depthM: 0.3; containerType: "Sterile HDPE 250mL"; containerCount: 1; sealNumber: "SL-9101"; preservation: "Na2S2O3 4C"; sampleTempC: 3.1; notes: "Recreational reach monitoring"})
	$sampleSvc.addRequestedTest(Num($rRV1.sampleID); $aEcoli.ID; $mSurf.ID; $pTech.ID; "2026-09-28T08:15:00Z")
	var $rIN1 : Object:=$sampleSvc.registerSample({sampleCode: "CBK-26-IN-001"; projectID: $prIN.ID; siteID: $sIN1.ID; samplerID: $pTech.ID; sampleKind: "Primary"; matrixType: "Surface Water"; collectionDate: !2026-09-22!; collectionTime: "10:15"; collectionTimestamp: "2026-09-22T10:15:00Z"; depthM: 0.2; containerType: "HDPE 500mL"; containerCount: 1; sealNumber: "SL-9201"; preservation: "HNO3 pH<2"; sampleTempC: 4.0; notes: "First-flush stormwater event"})
	var $rtIN1 : Object:=$sampleSvc.addRequestedTest(Num($rIN1.sampleID); $aZn.ID; $mIndZn.ID; $pTech.ID; "2026-09-22T10:30:00Z")
	$labSvc.recordOriginalResult({resultCode: "RES-IN001-ZN-1"; sampleID: Num($rIN1.sampleID); sampleRequestedTestID: Num($rtIN1.requestedTestID); analyteID: $aZn.ID; methodID: $mIndZn.ID; measuredValue: 0.024; unit: "mg/L"; detectionLimit: 0.005; qualifier: "="; analysisTimestamp: "2026-09-25T15:00:00Z"; enteredByID: $pLab.ID})
	// 16. Saved searches
	var $searchSvc : cs.FL_SearchService:=cs.FL_SearchService.new()
	$searchSvc.saveSearch("Open Exceedances"; "Results"; "Exceedance"; {status: "Exceedance"}; True; "Dr. Hannah Mercer")
	$searchSvc.saveSearch("Rejected Holding-Time Tests"; "Samples"; ""; {status: "Partially Rejected"}; True; "Amara Okafor")
	$searchSvc.saveSearch("Alder Creek Groundwater"; "All"; "CBK-26-GW"; {}; True; "Dr. Claire Bennett")
	$audit.log("System"; 0; "SEED"; "DemoSeeded"; $pSci.ID; "Info"; "Deterministic Clearbrook Environmental dataset initialized cleanly."; ""; "Complete")
	return $util.ok({skipped: False; counts: This.counts()})

Function counts() : Object
	return {clients: ds.Clients.all().length; people: ds.People.all().length; projects: ds.Projects.all().length; sites: ds.Sites.all().length; analytes: ds.Analytes.all().length; methods: ds.AnalyticalMethods.all().length; criteriaSets: ds.CriteriaSets.all().length; criteriaLimits: ds.CriteriaLimits.all().length; samplingPlans: ds.SamplingPlans.all().length; planItems: ds.PlanItems.all().length; fieldVisits: ds.FieldVisits.all().length; samples: ds.Samples.all().length; requestedTests: ds.SampleRequestedTests.all().length; custodyEvents: ds.CustodyEvents.all().length; labSubmissions: ds.LabSubmissions.all().length; analyticalResults: ds.AnalyticalResults.all().length; reports: ds.Reports.all().length; snapshotItems: ds.ReportSnapshotItems.all().length; auditLogs: ds.AuditLogs.all().length; savedSearches: ds.SavedSearches.all().length; sampleCodeRegistry: ds.SampleCodeRegistry.all().length; apiCache: ds.ApiCache.all().length}

Function upsertClient($code : Text; $name : Text; $type : Text; $contact : Text; $email : Text; $phone : Text; $city : Text; $region : Text) : cs.ClientsEntity
	var $e : cs.ClientsEntity:=ds.Clients.query("clientCode = :1"; $code).first()
	If ($e=Null)
		$e:=ds.Clients.new()
		$e.clientCode:=$code
		$e.clientName:=$name
		$e.clientType:=$type
		$e.contactName:=$contact
		$e.contactEmail:=$email
		$e.contactPhone:=$phone
		$e.city:=$city
		$e.region:=$region
		$e.isActive:=True
		$e.save()
	End if 
	return $e

Function upsertPerson($code : Text; $name : Text; $role : Text; $org : Text; $email : Text; $cred : Text; $internal : Boolean) : cs.PeopleEntity
	var $e : cs.PeopleEntity:=ds.People.query("personCode = :1"; $code).first()
	If ($e=Null)
		$e:=ds.People.new()
		$e.personCode:=$code
		$e.fullName:=$name
		$e.roleName:=$role
		$e.organization:=$org
		$e.email:=$email
		$e.credential:=$cred
		$e.isInternal:=$internal
		$e.isActive:=True
		$e.save()
	End if 
	return $e

Function upsertAnalyte($code : Text; $name : Text; $cas : Text; $group : Text; $unit : Text; $rl : Real) : cs.AnalytesEntity
	var $e : cs.AnalytesEntity:=ds.Analytes.query("analyteCode = :1"; $code).first()
	If ($e=Null)
		$e:=ds.Analytes.new()
		$e.analyteCode:=$code
		$e.analyteName:=$name
		$e.casNumber:=$cas
		$e.analyteGroup:=$group
		$e.defaultUnit:=$unit
		$e.defaultReportingLimit:=$rl
		$e.save()
	End if 
	return $e

Function upsertMethod($code : Text; $name : Text; $auth : Text; $matrix : Text; $cont : Text; $pres : Text; $holdHrs : Real; $tat : Integer; $acc : Boolean) : cs.AnalyticalMethodsEntity
	var $e : cs.AnalyticalMethodsEntity:=ds.AnalyticalMethods.query("methodCode = :1"; $code).first()
	If ($e=Null)
		$e:=ds.AnalyticalMethods.new()
		$e.methodCode:=$code
		$e.methodName:=$name
		$e.authority:=$auth
		$e.matrixType:=$matrix
		$e.requiredContainer:=$cont
		$e.requiredPreservation:=$pres
		$e.holdingTimeHours:=$holdHrs
		$e.defaultTurnaroundDays:=$tat
		$e.isAccredited:=$acc
		$e.save()
	End if 
	return $e

Function upsertProject($code : Text; $name : Text; $clientID : Integer; $leadID : Integer; $cat : Text; $status : Text; $startD : Date; $targetD : Date; $freq : Text; $obj : Text; $demo : Boolean) : cs.ProjectsEntity
	var $e : cs.ProjectsEntity:=ds.Projects.query("projectCode = :1"; $code).first()
	If ($e=Null)
		$e:=ds.Projects.new()
		$e.projectCode:=$code
		$e.projectName:=$name
		$e.clientID:=$clientID
		$e.leadScientistID:=$leadID
		$e.siteCategory:=$cat
		$e.projectStatus:=$status
		$e.startDate:=$startD
		$e.targetDate:=$targetD
		$e.samplingFrequency:=$freq
		$e.objectives:=$obj
		$e.isDemo:=$demo
		$e.save()
	End if 
	return $e

Function upsertProjectAnalyte($projID : Integer; $analyteID : Integer; $methodID : Integer; $rl : Real; $unit : Text; $mand : Boolean)
	If (ds.ProjectAnalytes.query("projectID = :1 and analyteID = :2 and methodID = :3"; $projID; $analyteID; $methodID).length=0)
		var $e : cs.ProjectAnalytesEntity:=ds.ProjectAnalytes.new()
		$e.projectID:=$projID
		$e.analyteID:=$analyteID
		$e.methodID:=$methodID
		$e.reportingLimit:=$rl
		$e.unit:=$unit
		$e.isMandatory:=$mand
		$e.save()
	End if 

Function upsertSite($code : Text; $name : Text; $projID : Integer; $matrix : Text; $lat : Real; $lon : Real; $elev : Real; $desc : Text) : cs.SitesEntity
	var $e : cs.SitesEntity:=ds.Sites.query("siteCode = :1"; $code).first()
	If ($e=Null)
		$e:=ds.Sites.new()
		$e.siteCode:=$code
		$e.siteName:=$name
		$e.projectID:=$projID
		$e.matrixDefault:=$matrix
		$e.latitude:=$lat
		$e.longitude:=$lon
		$e.elevationM:=$elev
		$e.datum:="WGS84"
		$e.locationDesc:=$desc
		$e.siteStatus:="Active"
		$e.save()
	End if 
	return $e

Function upsertCriteriaSet($code : Text; $name : Text; $projID : Integer; $ver : Integer; $eff : Date; $auth : Text; $status : Text) : cs.CriteriaSetsEntity
	var $e : cs.CriteriaSetsEntity:=ds.CriteriaSets.query("criteriaCode = :1"; $code).first()
	If ($e=Null)
		$e:=ds.CriteriaSets.new()
		$e.criteriaCode:=$code
		$e.criteriaName:=$name
		$e.projectID:=$projID
		$e.versionNumber:=$ver
		$e.effectiveDate:=$eff
		$e.authorityRef:=$auth
		$e.criteriaStatus:=$status
		$e.save()
	End if 
	return $e

Function upsertLimit($setID : Integer; $analyteID : Integer; $matrix : Text; $val : Real; $unit : Text; $op : Text; $sev : Text)
	If (ds.CriteriaLimits.query("criteriaSetID = :1 and analyteID = :2"; $setID; $analyteID).length=0)
		var $e : cs.CriteriaLimitsEntity:=ds.CriteriaLimits.new()
		$e.criteriaSetID:=$setID
		$e.analyteID:=$analyteID
		$e.matrixType:=$matrix
		$e.limitValue:=$val
		$e.unit:=$unit
		$e.comparisonOp:=$op
		$e.severity:=$sev
		$e.save()
	End if 

Function upsertPlan($code : Text; $name : Text; $projID : Integer; $dt : Date; $freq : Text; $status : Text; $appID : Integer) : cs.SamplingPlansEntity
	var $e : cs.SamplingPlansEntity:=ds.SamplingPlans.query("planCode = :1"; $code).first()
	If ($e=Null)
		$e:=ds.SamplingPlans.new()
		$e.planCode:=$code
		$e.planName:=$name
		$e.projectID:=$projID
		$e.plannedDate:=$dt
		$e.frequency:=$freq
		$e.planStatus:=$status
		$e.approvedByID:=$appID
		$e.approvedAt:=cs.FL_Util.new().nowIso()
		$e.save()
	End if 
	return $e

Function upsertPlanItem($planID : Integer; $siteID : Integer; $kind : Text; $matrix : Text; $depth : Real; $cont : Text; $pres : Text; $meas : Text; $meth : Text; $ord : Integer; $done : Boolean)
	If (ds.PlanItems.query("samplingPlanID = :1 and siteID = :2 and sampleKind = :3"; $planID; $siteID; $kind).length=0)
		var $e : cs.PlanItemsEntity:=ds.PlanItems.new()
		$e.samplingPlanID:=$planID
		$e.siteID:=$siteID
		$e.sampleKind:=$kind
		$e.matrixType:=$matrix
		$e.plannedDepthM:=$depth
		$e.containerType:=$cont
		$e.preservation:=$pres
		$e.fieldMeasurements:=$meas
		$e.requestedMethodsText:=$meth
		$e.sortOrder:=$ord
		$e.isCompleted:=$done
		$e.save()
	End if 

Function upsertVisit($code : Text; $projID : Integer; $planID : Integer; $siteID : Integer; $samplerID : Integer; $dt : Date; $arr : Text; $dep : Text; $lat : Real; $lon : Real; $elev : Real; $wx : Text; $airT : Real; $rain : Real; $wind : Real; $src : Text; $siteCond : Text; $ph : Real; $ec : Real; $wt : Real; $do : Real; $turb : Real; $dev : Text; $att : Text; $status : Text) : cs.FieldVisitsEntity
	var $e : cs.FieldVisitsEntity:=ds.FieldVisits.query("visitCode = :1"; $code).first()
	If ($e=Null)
		$e:=ds.FieldVisits.new()
		$e.visitCode:=$code
		$e.projectID:=$projID
		$e.samplingPlanID:=$planID
		$e.siteID:=$siteID
		$e.samplerID:=$samplerID
		$e.visitDate:=$dt
		$e.arrivalTime:=$arr
		$e.departureTime:=$dep
		$e.latitude:=$lat
		$e.longitude:=$lon
		$e.elevationM:=$elev
		$e.weatherCondition:=$wx
		$e.airTempC:=$airT
		$e.rainfallMm:=$rain
		$e.windKph:=$wind
		$e.weatherSource:=$src
		$e.siteCondition:=$siteCond
		$e.fieldPh:=$ph
		$e.fieldEcUs:=$ec
		$e.fieldTempC:=$wt
		$e.fieldDoMgL:=$do
		$e.fieldTurbidityNtu:=$turb
		$e.deviations:=$dev
		$e.attachmentRefs:=$att
		$e.visitStatus:=$status
		$e.save()
	End if 
	return $e
