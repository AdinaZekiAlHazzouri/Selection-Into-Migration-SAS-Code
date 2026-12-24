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

data temp1; set created.hrs_mhas_paper1_wts122019;
heightcm = height*100;
/*1-Re-categorize gender*/
if ragender = 1 then male = 1;
else if ragender = 2 then male = 0;

/*2-Mortality*/
/*sensitivity analysis*/
	*if mortality = 2 then mortality_bi = .;
	*else mortality_bi = mortality;

	if mortality = 2 then mortality_bi = 0;
	else mortality_bi = mortality;

/*3-Days to follow up*/
	if hrs = 0 then do;
		if mortality_bi = 1 then dayfl = MDY(radmonth,1,radyear)-MDY(firstIWMONTH,1,firstIWYEAR);
		if mortality_bi = 0 then dayfl = MDY(2,28,2013)-MDY(firstIWMONTH,1,firstIWYEAR);
	end;
	if hrs = 1 then do;
		if mortality_bi = 1 then dayfl = MDY(radmonth,1,radyear)-MDY(firstIWMONTH,1,firstIWYEAR);
		if mortality_bi = 0 then dayfl = MDY(4,30,2013)-MDY(firstIWMONTH,1,firstIWYEAR);
	end;
	if dayfl < 0 then dayfl = .;

/*Create missing indicator to not drop vars in the models*/
if rameduc_m in (.D, .M, .P, .R) then do;
	rameduc_m=0; 
	rameduc_miss=1;
end;
else rameduc_miss=0;

if rafeduc_m in (.D, .M, .P, .R) then do;
	rafeduc_m=0;
	rafeduc_miss=1;
end;
else rafeduc_miss=0;

/*own education*/
if raedyrs=.M then raedyrs_miss=1;
else raedyrs_miss=0;

/*marital status*/
if agefstm in (., .N) then do;
   agefstm_miss=1;
end;
else agefstm_miss=0;
/*smoking status*/
if agefstsmk = .N then do;
	agefstsmk_miss=1;
end;
else agefstsmk_miss=0;
/*working status*/
if agefstjob in (.N, .M) then do;
	agefstjob_miss=1;
end;
else agefstjob_miss=0;
  
	mig_lt18=0;
	mig18_34=0;
	mig_gt34=0;
if agefstmig ne .N and agefstmig<18 then mig_lt18=1;
if agefstmig ne .N and 18<=agefstmig<=34 then mig18_34=1;
if agefstmig ne .N and agefstmig>34 then mig_gt34=1;

run;


data temp1m; set temp1;
where male=1; run;
data temp1f; set temp1;
where male=0; run;


/*Test the propotional hazard assumption*/
proc lifetest data = temp1 plot=(s, lls);
time dayfl*mortality_bi(0);
strata migration_bi;
run;

*OVERALL MODELS (non startified);

/*model 1 - adjusted for age gender and byear*/
proc phreg data=temp1 covs(aggregate);
class hhid; 
model dayfl*mortality_bi(0)= migration_bi male firstage rabyear/risklimits;
id hhid;
run; 
/*model 2 - additionally adjusted for parental education*/
proc phreg data=temp1 covs(aggregate);
class hhid rameduc_m rafeduc_m;
model dayfl*mortality_bi(0)= migration_bi male firstage rabyear rameduc_m rameduc_miss rafeduc_m rafeduc_miss/risklimits; 
id hhid;
run;
/*model 3 - additionally adjusted for baseline covariates*/
proc phreg data=temp1 covs(aggregate);
class hhid rameduc_m rafeduc_m;
model dayfl*mortality_bi(0)= migration_bi male firstage rabyear rameduc_m rameduc_miss rafeduc_m rafeduc_miss 
raedyrs raedyrs_miss heightcm agefstm agefstm_miss agefstsmk agefstsmk_miss agefstjob agefstjob_miss/risklimits; 
id hhid;
run;
/*model 4 - model 2 + IPTW*/
proc phreg data=temp1 covs(aggregate);
class hhid rameduc_m rafeduc_m;
model dayfl*mortality_bi(0)= migration_bi male firstage rabyear rameduc_m rameduc_miss rafeduc_m rafeduc_miss/risklimits; 
weight s_weight_trm;
id hhid;
run;


