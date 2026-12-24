/* mock data standing in for created.hrs_mhas_paper1_wts122019
   (100 people; column names follow the original script) */
libname created '.';
options nofmterr;
data created.hrs_mhas_paper1_wts122019;
  call streaminit(77);
  do i = 1 to 100;
    hhidpn = 1000 + i;
    hhid = 500 + ceil(i/2);
    ragender = 1 + (rand('uniform')>0.5);
    hrs = (rand('uniform')>0.5);
    migration_bi = (rand('uniform')>0.7);
    height = 1.5 + rand('uniform')*0.35;
    rabyear = 1930 + floor(rand('uniform')*25);
    firstage = 50 + floor(rand('uniform')*15);
    firstIWYEAR = 2001 + floor(rand('uniform')*2);
    firstIWMONTH = 1 + floor(rand('uniform')*12);
    mortality = floor(rand('uniform')*3);
    radyear = firstIWYEAR + 1 + floor(rand('uniform')*10);
    radmonth = 1 + floor(rand('uniform')*12);
    u = rand('uniform');
    if u < 0.1 then rameduc_m = .D; else rameduc_m = 1 + floor(rand('uniform')*3);
    u = rand('uniform');
    if u < 0.1 then rafeduc_m = .M; else rafeduc_m = 1 + floor(rand('uniform')*3);
    u = rand('uniform');
    if u < 0.1 then raedyrs = .M; else raedyrs = floor(rand('uniform')*17);
    u = rand('uniform');
    if u < 0.1 then agefstm = .N; else agefstm = 18 + floor(rand('uniform')*12);
    u = rand('uniform');
    if u < 0.2 then agefstsmk = .N; else agefstsmk = 14 + floor(rand('uniform')*15);
    u = rand('uniform');
    if u < 0.1 then agefstjob = .N; else agefstjob = 14 + floor(rand('uniform')*10);
    u = rand('uniform');
    if u < 0.5 then agefstmig = .N; else agefstmig = 10 + floor(rand('uniform')*45);
    s_weight_trm = 0.5 + rand('uniform')*2;
    CumPr_Mex = rand('uniform');
    output;
  end;
  drop i u;
run;

/*****************************************************************************************************************/

data plot; set created.hrs_mhas_paper1_wts122019; run;

data plot; set plot;
CumPr_tous = 1 - CumPr_Mex; run;

/* plotting the estimated propensity score  */
data tmp1 tmp2 ;
	set plot (keep = migration_bi CumPr_tous) ;
	CumPr_tous = round(CumPr_tous,0.05);
	if migration_bi = 0 then output tmp1 ;
	if migration_bi = 1 then output tmp2 ;
run;

proc freq data = tmp1 noprint  ;
	table CumPr_tous / out = migration_bi0 (keep = CumPr_tous count ) ;
run;

proc freq data = tmp2 noprint ;
	table CumPr_tous / out = migration_bi1 (keep = CumPr_tous count );
run;

data tmp3 ; 
	merge migration_bi0 (in = a rename = (count = count0) ) migration_bi1  (in = b rename = (count = count1));
	by CumPr_tous ;
	label CumPr_tous="Probability of migrating to the U.S."
    	  count0="No. Subjects"
    	  count1="No. Subjects" 
      	;
	if count0 = . then count0 = 0 ;
	if count1 = . then count1 = 0 ;
	count1 = -1 * count1 ;
	count2 = -1 *count1 ;
run;
 
proc format;
   picture positive 
     low-<0='000,000'
     0<-high='000,000';
run; 
ods graphics / reset border=off width=600px height=400px imagefmt=pdf  ;
title ;	footnote ;

data sganno;
	function ="text" ; label ="Non-migrant" ; textcolor ="black" ; position = "left" ; x1 = 95 ; y1 = 95 ; size=6 ; 
	x1space="wallpercent" ; y1space = "wallpercent" ; output ;
	function ="text" ; label ="Migrant" ; textcolor ="black" ;  position = "left" ; x1 = 95 ; y1 = 3  ; size=6 ; 
	x1space="wallpercent" ; y1space = "wallpercent" ; output ;
run ;
 
proc sgplot data=tmp3 sganno=sganno noautolegend ;
    format count0 count1  positive.  ;
    vbar CumPr_tous / response=count0   legendlabel=" "   datalabel datalabelattrs=(size=8)   name='a0' nofill ;
    vbar CumPr_tous / response=count1   legendlabel=" "   datalabel datalabelattrs=(size=8)   name='a1'   fill fillattrs=(color=gray) ;
    xaxis labelattrs=(size=10) valueattrs=(size = 10) min = 0 max = 1.0;
    yaxis labelattrs=(size=10) valueattrs=(size = 10) values=(-1000 to 4500 by 500);
run;
