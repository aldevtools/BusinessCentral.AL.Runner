// Review round 4 of runner PR 10269: corpus PR 1937 ReportExtRequestPageMixedMirrorMore.al measures shapes E and F (the higher id
// declared first, added with addfirst) and the SaveValues OK close of shapes A, B and C; the S* tests past SC are the neighbors
// of that allowlist (al-sema lower/ext_mirror.rs `saved_pair`), which keep main's answer. D*, ESeed* and ASeed*: the parameters
// text seeds of `seed_pair` (D and E keep main's answer, A is measured) and D's set orders. Generated; checks expect the
// lower-id value stored.
table 72400 "NRY Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 72401 "NRY Log"
{
    SingleInstance = true;
    var
        Buffer: Text;

    procedure Add(Entry: Text)
    begin
        Buffer += Entry + ';';
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Buffer;
        Buffer := '';
        exit(Result);
    end;
}

report 72403 "NRY E"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRY Row") { } }
    requestpage
    {
        layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } }
    }
    protected var
        BaseVal: Integer;
        Shared: Text[30];
    var
        L: Codeunit "NRY Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 72405 "NRY E Hi" extends "NRY E"
{
    requestpage { layout { addfirst(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

reportextension 72404 "NRY E Lo" extends "NRY E"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
}

report 72406 "NRY F"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRY Row") { } }
    requestpage
    {
        layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } }
    }
    protected var
        BaseVal: Integer;
        Shared: Text[30];
    var
        L: Codeunit "NRY Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 72408 "NRY F Hi" extends "NRY F"
{
    requestpage { layout { addfirst(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
}

reportextension 72407 "NRY F Lo" extends "NRY F"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

report 72409 "NRY SA"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRY Row") { } }
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } }
    }
    protected var
        BaseVal: Integer;
        Shared: Text[30];
    var
        L: Codeunit "NRY Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 72410 "NRY SA Lo" extends "NRY SA"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
}

reportextension 72411 "NRY SA Hi" extends "NRY SA"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

report 72412 "NRY SB"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRY Row") { } }
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } }
    }
    protected var
        BaseVal: Integer;
        Shared: Text[30];
    var
        L: Codeunit "NRY Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 72413 "NRY SB Lo" extends "NRY SB"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

reportextension 72414 "NRY SB Hi" extends "NRY SB"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
}

report 72415 "NRY SC"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRY Row") { } }
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } }
    }
    protected var
        BaseVal: Integer;
        Shared: Text[30];
    var
        L: Codeunit "NRY Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 72416 "NRY SC Lo" extends "NRY SC"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
}

reportextension 72417 "NRY SC Hi" extends "NRY SC"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
}

report 72418 "NRY SE"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRY Row") { } }
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } }
    }
    protected var
        BaseVal: Integer;
        Shared: Text[30];
    var
        L: Codeunit "NRY Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 72420 "NRY SE Hi" extends "NRY SE"
{
    requestpage { layout { addfirst(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

reportextension 72419 "NRY SE Lo" extends "NRY SE"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
}

report 72421 "NRY SF"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRY Row") { } }
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } }
    }
    protected var
        BaseVal: Integer;
        Shared: Text[30];
    var
        L: Codeunit "NRY Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 72423 "NRY SF Hi" extends "NRY SF"
{
    requestpage { layout { addfirst(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
}

reportextension 72422 "NRY SF Lo" extends "NRY SF"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

report 72424 "NRY SCRev"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRY Row") { } }
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } }
    }
    protected var
        BaseVal: Integer;
        Shared: Text[30];
    var
        L: Codeunit "NRY Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 72426 "NRY SCRev Hi" extends "NRY SCRev"
{
    requestpage { layout { addfirst(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
}

reportextension 72425 "NRY SCRev Lo" extends "NRY SCRev"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
}

report 72427 "NRY SD"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRY Row") { } }
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } }
    }
    protected var
        BaseVal: Integer;
        Shared: Text[30];
    var
        L: Codeunit "NRY Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 72428 "NRY SD Lo" extends "NRY SD"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
    procedure Touch()
    begin
    end;
}

reportextension 72429 "NRY SD Hi" extends "NRY SD"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
}

report 72430 "NRY SBoth"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRY Row") { } }
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } }
    }
    protected var
        BaseVal: Integer;
        Shared: Text[30];
    var
        L: Codeunit "NRY Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 72431 "NRY SBoth Lo" extends "NRY SBoth"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

reportextension 72432 "NRY SBoth Hi" extends "NRY SBoth"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

report 72433 "NRY SInt"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRY Row") { } }
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } }
    }
    protected var
        BaseVal: Integer;
        Shared: Integer;
    var
        L: Codeunit "NRY Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 72434 "NRY SInt Lo" extends "NRY SInt"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
}

reportextension 72435 "NRY SInt Hi" extends "NRY SInt"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
}

report 72436 "NRY STwoCtl"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRY Row") { } }
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } }
    }
    protected var
        BaseVal: Integer;
        Shared: Text[30];
    var
        L: Codeunit "NRY Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 72437 "NRY STwoCtl Lo" extends "NRY STwoCtl"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } field(LoCtl2; Shared) { ApplicationArea = All; } } } }
}

reportextension 72438 "NRY STwoCtl Hi" extends "NRY STwoCtl"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
}

report 72439 "NRY SFiles"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRY Row") { } }
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } }
    }
    protected var
        BaseVal: Integer;
        Shared: Text[30];
    var
        L: Codeunit "NRY Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 72441 "NRY SFiles Hi" extends "NRY SFiles"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
}

report 72442 "NRY D"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRY Row") { } }
    requestpage
    {
        layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } }
    }
    protected var
        BaseVal: Integer;
        Shared: Text[30];
    var
        L: Codeunit "NRY Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 72443 "NRY D Lo" extends "NRY D"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
    procedure Touch()
    begin
    end;
}

reportextension 72444 "NRY D Hi" extends "NRY D"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
}

report 72445 "NRY ESeed"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRY Row") { } }
    requestpage
    {
        layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } }
    }
    protected var
        BaseVal: Integer;
        Shared: Text[30];
    var
        L: Codeunit "NRY Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 72447 "NRY ESeed Hi" extends "NRY ESeed"
{
    requestpage { layout { addfirst(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

reportextension 72446 "NRY ESeed Lo" extends "NRY ESeed"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
}

report 72448 "NRY ASeed"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRY Row") { } }
    requestpage
    {
        layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } }
    }
    protected var
        BaseVal: Integer;
        Shared: Text[30];
    var
        L: Codeunit "NRY Log";
    trigger OnPreReport()
    begin
        L.Add('pre shared=' + Format(Shared));
    end;
}

reportextension 72449 "NRY ASeed Lo" extends "NRY ASeed"
{
    requestpage { layout { addlast(G) { field(LoCtl; Shared) { ApplicationArea = All; } } } }
}

reportextension 72450 "NRY ASeed Hi" extends "NRY ASeed"
{
    requestpage { layout { addlast(G) { field(HiCtl; Shared) { ApplicationArea = All; } } } }
    trigger OnPreReport()
    begin
    end;
}

codeunit 72402 "NRY Review R4 Neighbors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "NRY Log";
        Step: Integer;
        LoVal: Text;
        HiVal: Text;

    local procedure Start()
    begin
        L.Take();
        LoVal := 'lo';
        HiVal := 'hi';
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;

    local procedure Options(Parameters: Text): Text
    begin
        exit(Parameters.Substring(Parameters.IndexOf('<Options>') + 9, Parameters.IndexOf('</Options>') - Parameters.IndexOf('<Options>') - 9));
    end;

    [Test]
    [HandlerFunctions('EHandler')]
    procedure E_Run_SetHiCtl_Dead()
    begin
        Start();
        Step := 1;
        Report.Run(Report::"NRY E");
        Check('open: hi=[] lo=[];pre shared=;', L.Take());
    end;

    [Test]
    [HandlerFunctions('EHandler')]
    procedure E_Run_SetLoCtl_Written()
    begin
        Start();
        Step := 2;
        Report.Run(Report::"NRY E");
        Check('open: hi=[] lo=[];pre shared=lo;', L.Take());
    end;

    [Test]
    [HandlerFunctions('EHandler')]
    procedure E_RunRequestPage_SetHiCtl_ListedEmpty()
    begin
        Start();
        Step := 1;
        Check('<Field name="BaseVal">0</Field><Field name="Shared" />', Options(Report.RunRequestPage(Report::"NRY E")));
    end;

    [Test]
    [HandlerFunctions('EHandler')]
    procedure E_RunRequestPage_SetLoCtl_Listed()
    begin
        Start();
        Step := 2;
        Check('<Field name="BaseVal">0</Field><Field name="Shared">lo</Field>', Options(Report.RunRequestPage(Report::"NRY E")));
    end;

    [Test]
    [HandlerFunctions('FHandler')]
    procedure F_Run_SetHiCtl_Dead()
    begin
        Start();
        Step := 1;
        Report.Run(Report::"NRY F");
        Check('open: hi=[] lo=[];pre shared=;', L.Take());
    end;

    [Test]
    [HandlerFunctions('FHandler')]
    procedure F_Run_SetLoCtl_Written()
    begin
        Start();
        Step := 2;
        Report.Run(Report::"NRY F");
        Check('open: hi=[] lo=[];pre shared=lo;', L.Take());
    end;

    [Test]
    [HandlerFunctions('FHandler')]
    procedure F_RunRequestPage_SetHiCtl_ListedEmpty()
    begin
        Start();
        Step := 1;
        Check('<Field name="BaseVal">0</Field><Field name="Shared" />', Options(Report.RunRequestPage(Report::"NRY F")));
    end;

    [Test]
    [HandlerFunctions('FHandler')]
    procedure F_RunRequestPage_SetLoCtl_Listed()
    begin
        Start();
        Step := 2;
        Check('<Field name="BaseVal">0</Field><Field name="Shared">lo</Field>', Options(Report.RunRequestPage(Report::"NRY F")));
    end;

    [Test]
    [HandlerFunctions('SAHandler')]
    procedure SA_OkClose_LowerIdStored()
    begin
        Start();
        LoVal := 'kept';
        HiVal := 'other';
        Step := 2;
        Report.Run(Report::"NRY SA");
        Step := 3;
        Report.Run(Report::"NRY SA");
        Step := 1;
        Report.Run(Report::"NRY SA");
        Step := 3;
        Report.Run(Report::"NRY SA");
        Check('open: hi=[] lo=[];pre shared=kept;open: hi=[kept] lo=[kept];open: hi=[kept] lo=[kept];pre shared=kept;open: hi=[kept] lo=[kept];', L.Take());
        Step := 4;
        Check('<Field name="BaseVal">0</Field><Field name="Shared" />', Options(Report.RunRequestPage(Report::"NRY SA")));
        Check('open: hi=[] lo=[];', L.Take());
    end;

    [Test]
    [HandlerFunctions('SAHandler')]
    procedure SA_HandlerLeavesOpen_Refused()
    begin
        Start();
        Step := 5;
        Report.Run(Report::"NRY SA");
        Check('open: hi=[] lo=[];', L.Take());
    end;

    [Test]
    [HandlerFunctions('SBHandler')]
    procedure SB_OkClose_LowerIdStored()
    begin
        Start();
        LoVal := 'kept';
        HiVal := 'other';
        Step := 2;
        Report.Run(Report::"NRY SB");
        Step := 3;
        Report.Run(Report::"NRY SB");
        Step := 1;
        Report.Run(Report::"NRY SB");
        Step := 3;
        Report.Run(Report::"NRY SB");
        Check('open: hi=[] lo=[];pre shared=kept;open: hi=[kept] lo=[kept];open: hi=[kept] lo=[kept];pre shared=kept;open: hi=[kept] lo=[kept];', L.Take());
        Step := 4;
        Check('<Field name="BaseVal">0</Field><Field name="Shared" />', Options(Report.RunRequestPage(Report::"NRY SB")));
        Check('open: hi=[] lo=[];', L.Take());
    end;

    [Test]
    [HandlerFunctions('SCHandler')]
    procedure SC_OkClose_LowerIdStored()
    begin
        Start();
        LoVal := 'kept';
        HiVal := 'other';
        Step := 2;
        Report.Run(Report::"NRY SC");
        Step := 3;
        Report.Run(Report::"NRY SC");
        Step := 1;
        Report.Run(Report::"NRY SC");
        Step := 3;
        Report.Run(Report::"NRY SC");
        Check('open: hi=[] lo=[];pre shared=kept;open: hi=[kept] lo=[kept];open: hi=[kept] lo=[kept];pre shared=kept;open: hi=[kept] lo=[kept];', L.Take());
        Step := 4;
        Check('<Field name="BaseVal">0</Field><Field name="Shared" />', Options(Report.RunRequestPage(Report::"NRY SC")));
        Check('open: hi=[] lo=[];', L.Take());
    end;

    [Test]
    [HandlerFunctions('SEHandler')]
    procedure SE_OkClose_LowerIdStored()
    begin
        Start();
        LoVal := 'kept';
        HiVal := 'other';
        Step := 2;
        Report.Run(Report::"NRY SE");
        Step := 3;
        Report.Run(Report::"NRY SE");
        Step := 1;
        Report.Run(Report::"NRY SE");
        Step := 3;
        Report.Run(Report::"NRY SE");
        Check('open: hi=[] lo=[];pre shared=kept;open: hi=[kept] lo=[kept];open: hi=[kept] lo=[kept];pre shared=kept;open: hi=[kept] lo=[kept];', L.Take());
    end;

    [Test]
    [HandlerFunctions('SFHandler')]
    procedure SF_OkClose_LowerIdStored()
    begin
        Start();
        LoVal := 'kept';
        HiVal := 'other';
        Step := 2;
        Report.Run(Report::"NRY SF");
        Step := 3;
        Report.Run(Report::"NRY SF");
        Step := 1;
        Report.Run(Report::"NRY SF");
        Step := 3;
        Report.Run(Report::"NRY SF");
        Check('open: hi=[] lo=[];pre shared=kept;open: hi=[kept] lo=[kept];open: hi=[kept] lo=[kept];pre shared=kept;open: hi=[kept] lo=[kept];', L.Take());
    end;

    [Test]
    [HandlerFunctions('SCRevHandler')]
    procedure SCRev_OkClose_LowerIdStored()
    begin
        Start();
        LoVal := 'kept';
        HiVal := 'other';
        Step := 2;
        Report.Run(Report::"NRY SCRev");
        Step := 3;
        Report.Run(Report::"NRY SCRev");
        Step := 1;
        Report.Run(Report::"NRY SCRev");
        Step := 3;
        Report.Run(Report::"NRY SCRev");
        Check('open: hi=[] lo=[];pre shared=kept;open: hi=[kept] lo=[kept];open: hi=[kept] lo=[kept];pre shared=kept;open: hi=[kept] lo=[kept];', L.Take());
    end;

    [Test]
    [HandlerFunctions('SDHandler')]
    procedure SD_OkClose_LowerIdStored()
    begin
        Start();
        LoVal := 'kept';
        HiVal := 'other';
        Step := 2;
        Report.Run(Report::"NRY SD");
        Step := 3;
        Report.Run(Report::"NRY SD");
        Step := 1;
        Report.Run(Report::"NRY SD");
        Step := 3;
        Report.Run(Report::"NRY SD");
        Check('open: hi=[] lo=[];pre shared=kept;open: hi=[kept] lo=[kept];open: hi=[kept] lo=[kept];pre shared=kept;open: hi=[kept] lo=[kept];', L.Take());
    end;

    [Test]
    [HandlerFunctions('SBothHandler')]
    procedure SBoth_OkClose_LowerIdStored()
    begin
        Start();
        LoVal := 'kept';
        HiVal := 'other';
        Step := 2;
        Report.Run(Report::"NRY SBoth");
        Step := 3;
        Report.Run(Report::"NRY SBoth");
        Step := 1;
        Report.Run(Report::"NRY SBoth");
        Step := 3;
        Report.Run(Report::"NRY SBoth");
        Check('open: hi=[] lo=[];pre shared=kept;open: hi=[kept] lo=[kept];open: hi=[kept] lo=[kept];pre shared=kept;open: hi=[kept] lo=[kept];', L.Take());
    end;

    [Test]
    [HandlerFunctions('SIntHandler')]
    procedure SInt_OkClose_LowerIdStored()
    begin
        Start();
        LoVal := '5';
        HiVal := '7';
        Step := 2;
        Report.Run(Report::"NRY SInt");
        Step := 3;
        Report.Run(Report::"NRY SInt");
        Step := 1;
        Report.Run(Report::"NRY SInt");
        Step := 3;
        Report.Run(Report::"NRY SInt");
        Check('open: hi=[0] lo=[0];pre shared=5;open: hi=[5] lo=[5];open: hi=[5] lo=[5];pre shared=5;open: hi=[5] lo=[5];', L.Take());
    end;

    [Test]
    [HandlerFunctions('STwoCtlHandler')]
    procedure STwoCtl_OkClose_LowerIdStored()
    begin
        Start();
        LoVal := 'kept';
        HiVal := 'other';
        Step := 2;
        Report.Run(Report::"NRY STwoCtl");
        Step := 3;
        Report.Run(Report::"NRY STwoCtl");
        Step := 1;
        Report.Run(Report::"NRY STwoCtl");
        Step := 3;
        Report.Run(Report::"NRY STwoCtl");
        Check('open: hi=[] lo=[];pre shared=kept;open: hi=[kept] lo=[kept];open: hi=[kept] lo=[kept];pre shared=kept;open: hi=[kept] lo=[kept];', L.Take());
    end;

    [Test]
    [HandlerFunctions('SFilesHandler')]
    procedure SFiles_OkClose_LowerIdStored()
    begin
        Start();
        LoVal := 'kept';
        HiVal := 'other';
        Step := 2;
        Report.Run(Report::"NRY SFiles");
        Step := 3;
        Report.Run(Report::"NRY SFiles");
        Step := 1;
        Report.Run(Report::"NRY SFiles");
        Step := 3;
        Report.Run(Report::"NRY SFiles");
        Check('open: hi=[] lo=[];pre shared=kept;open: hi=[kept] lo=[kept];open: hi=[kept] lo=[kept];pre shared=kept;open: hi=[kept] lo=[kept];', L.Take());
    end;

    [Test]
    [HandlerFunctions('DHandler')]
    procedure D_Run_SetHiThenLo_Chain()
    begin
        Start();
        Step := 6;
        Report.Run(Report::"NRY D");
        Check('open: hi=[] lo=[];set: hi=[lo] lo=[lo];pre shared=lo;', L.Take());
    end;

    [Test]
    [HandlerFunctions('DHandler')]
    procedure D_Run_SetLoThenHi_Chain()
    begin
        Start();
        Step := 7;
        Report.Run(Report::"NRY D");
        Check('open: hi=[] lo=[];set: hi=[lo] lo=[lo];pre shared=lo;', L.Take());
    end;

    [Test]
    [HandlerFunctions('DHandler')]
    procedure D_RunRequestPage_SetHiThenLo_Chain()
    begin
        Start();
        Step := 6;
        Check('<Field name="BaseVal">0</Field><Field name="Shared">lo</Field>', Options(Report.RunRequestPage(Report::"NRY D")));
    end;

    [Test]
    [HandlerFunctions('DHandler')]
    procedure D_RunRequestPage_SetLoThenHi_Chain()
    begin
        Start();
        Step := 7;
        Check('<Field name="BaseVal">0</Field><Field name="Shared">lo</Field>', Options(Report.RunRequestPage(Report::"NRY D")));
    end;

    [Test]
    [HandlerFunctions('DHandler')]
    procedure D_RunRequestPage_SeededByVariableName()
    var
        Params: Text;
    begin
        Start();
        Step := 4;
        Params := Report.RunRequestPage(Report::"NRY D");
        L.Take();
        Params := Params.Replace('<Field name="Shared" />', '<Field name="Shared">seed</Field>');
        Check('<Field name="BaseVal">0</Field><Field name="Shared">seed</Field>', Options(Report.RunRequestPage(Report::"NRY D", Params)));
        Check('open: hi=[seed] lo=[seed];', L.Take());
    end;

    [Test]
    [HandlerFunctions('DHandler')]
    procedure D_RunRequestPage_SeededByLoCtlName()
    var
        Params: Text;
    begin
        Start();
        Step := 4;
        Params := Report.RunRequestPage(Report::"NRY D");
        L.Take();
        Params := Params.Replace('<Field name="Shared" />', '<Field name="LoCtl">seed</Field>');
        Check('<Field name="BaseVal">0</Field><Field name="Shared" />', Options(Report.RunRequestPage(Report::"NRY D", Params)));
        Check('open: hi=[] lo=[];', L.Take());
    end;

    [Test]
    [HandlerFunctions('DHandler')]
    procedure D_Execute_SeededByVariableName()
    var
        Params: Text;
    begin
        Start();
        Step := 4;
        Params := Report.RunRequestPage(Report::"NRY D");
        L.Take();
        Params := Params.Replace('<Field name="Shared" />', '<Field name="Shared">seed</Field>');
        Report.Execute(Report::"NRY D", Params);
        Check('pre shared=seed;', L.Take());
    end;

    [Test]
    [HandlerFunctions('DHandler')]
    procedure D_Execute_SeededByLoCtlName()
    var
        Params: Text;
    begin
        Start();
        Step := 4;
        Params := Report.RunRequestPage(Report::"NRY D");
        L.Take();
        Params := Params.Replace('<Field name="Shared" />', '<Field name="LoCtl">seed</Field>');
        Report.Execute(Report::"NRY D", Params);
        Check('pre shared=;', L.Take());
    end;

    [Test]
    [HandlerFunctions('ESeedHandler')]
    procedure ESeed_RunRequestPage_SeededByVariableName()
    var
        Params: Text;
    begin
        Start();
        Step := 4;
        Params := Report.RunRequestPage(Report::"NRY ESeed");
        L.Take();
        Params := Params.Replace('<Field name="Shared" />', '<Field name="Shared">seed</Field>');
        Check('<Field name="BaseVal">0</Field><Field name="Shared">seed</Field>', Options(Report.RunRequestPage(Report::"NRY ESeed", Params)));
        Check('open: hi=[seed] lo=[seed];', L.Take());
    end;

    [Test]
    [HandlerFunctions('ESeedHandler')]
    procedure ESeed_RunRequestPage_SeededByLoCtlName()
    var
        Params: Text;
    begin
        Start();
        Step := 4;
        Params := Report.RunRequestPage(Report::"NRY ESeed");
        L.Take();
        Params := Params.Replace('<Field name="Shared" />', '<Field name="LoCtl">seed</Field>');
        Check('<Field name="BaseVal">0</Field><Field name="Shared" />', Options(Report.RunRequestPage(Report::"NRY ESeed", Params)));
        Check('open: hi=[] lo=[];', L.Take());
    end;

    [Test]
    [HandlerFunctions('ESeedHandler')]
    procedure ESeed_Execute_SeededByVariableName()
    var
        Params: Text;
    begin
        Start();
        Step := 4;
        Params := Report.RunRequestPage(Report::"NRY ESeed");
        L.Take();
        Params := Params.Replace('<Field name="Shared" />', '<Field name="Shared">seed</Field>');
        Report.Execute(Report::"NRY ESeed", Params);
        Check('pre shared=seed;', L.Take());
    end;

    [Test]
    [HandlerFunctions('ESeedHandler')]
    procedure ESeed_Execute_SeededByLoCtlName()
    var
        Params: Text;
    begin
        Start();
        Step := 4;
        Params := Report.RunRequestPage(Report::"NRY ESeed");
        L.Take();
        Params := Params.Replace('<Field name="Shared" />', '<Field name="LoCtl">seed</Field>');
        Report.Execute(Report::"NRY ESeed", Params);
        Check('pre shared=;', L.Take());
    end;

    [Test]
    [HandlerFunctions('ASeedHandler')]
    procedure ASeed_RunRequestPage_SeededByVariableName()
    var
        Params: Text;
    begin
        Start();
        Step := 4;
        Params := Report.RunRequestPage(Report::"NRY ASeed");
        L.Take();
        Params := Params.Replace('<Field name="Shared" />', '<Field name="Shared">seed</Field>');
        Check('<Field name="BaseVal">0</Field><Field name="Shared">seed</Field>', Options(Report.RunRequestPage(Report::"NRY ASeed", Params)));
        Check('open: hi=[seed] lo=[seed];', L.Take());
    end;

    [Test]
    [HandlerFunctions('ASeedHandler')]
    procedure ASeed_RunRequestPage_SeededByLoCtlName()
    var
        Params: Text;
    begin
        Start();
        Step := 4;
        Params := Report.RunRequestPage(Report::"NRY ASeed");
        L.Take();
        Params := Params.Replace('<Field name="Shared" />', '<Field name="LoCtl">seed</Field>');
        Check('<Field name="BaseVal">0</Field><Field name="Shared" />', Options(Report.RunRequestPage(Report::"NRY ASeed", Params)));
        Check('open: hi=[] lo=[];', L.Take());
    end;

    [RequestPageHandler]
    procedure EHandler(var RP: TestRequestPage "NRY E")
    begin
        L.Add('open: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        case Step of
            1:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.OK().Invoke();
                end;
            2:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.OK().Invoke();
                end;
            3:
                RP.Cancel().Invoke();
            4:
                RP.OK().Invoke();
            5:
                ;
            6:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.LoCtl.SetValue(LoVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
            7:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.HiCtl.SetValue(HiVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
        end;
    end;

    [RequestPageHandler]
    procedure FHandler(var RP: TestRequestPage "NRY F")
    begin
        L.Add('open: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        case Step of
            1:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.OK().Invoke();
                end;
            2:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.OK().Invoke();
                end;
            3:
                RP.Cancel().Invoke();
            4:
                RP.OK().Invoke();
            5:
                ;
            6:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.LoCtl.SetValue(LoVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
            7:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.HiCtl.SetValue(HiVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
        end;
    end;

    [RequestPageHandler]
    procedure SAHandler(var RP: TestRequestPage "NRY SA")
    begin
        L.Add('open: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        case Step of
            1:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.OK().Invoke();
                end;
            2:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.OK().Invoke();
                end;
            3:
                RP.Cancel().Invoke();
            4:
                RP.OK().Invoke();
            5:
                ;
            6:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.LoCtl.SetValue(LoVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
            7:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.HiCtl.SetValue(HiVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
        end;
    end;

    [RequestPageHandler]
    procedure SBHandler(var RP: TestRequestPage "NRY SB")
    begin
        L.Add('open: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        case Step of
            1:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.OK().Invoke();
                end;
            2:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.OK().Invoke();
                end;
            3:
                RP.Cancel().Invoke();
            4:
                RP.OK().Invoke();
            5:
                ;
            6:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.LoCtl.SetValue(LoVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
            7:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.HiCtl.SetValue(HiVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
        end;
    end;

    [RequestPageHandler]
    procedure SCHandler(var RP: TestRequestPage "NRY SC")
    begin
        L.Add('open: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        case Step of
            1:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.OK().Invoke();
                end;
            2:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.OK().Invoke();
                end;
            3:
                RP.Cancel().Invoke();
            4:
                RP.OK().Invoke();
            5:
                ;
            6:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.LoCtl.SetValue(LoVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
            7:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.HiCtl.SetValue(HiVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
        end;
    end;

    [RequestPageHandler]
    procedure SEHandler(var RP: TestRequestPage "NRY SE")
    begin
        L.Add('open: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        case Step of
            1:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.OK().Invoke();
                end;
            2:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.OK().Invoke();
                end;
            3:
                RP.Cancel().Invoke();
            4:
                RP.OK().Invoke();
            5:
                ;
            6:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.LoCtl.SetValue(LoVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
            7:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.HiCtl.SetValue(HiVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
        end;
    end;

    [RequestPageHandler]
    procedure SFHandler(var RP: TestRequestPage "NRY SF")
    begin
        L.Add('open: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        case Step of
            1:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.OK().Invoke();
                end;
            2:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.OK().Invoke();
                end;
            3:
                RP.Cancel().Invoke();
            4:
                RP.OK().Invoke();
            5:
                ;
            6:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.LoCtl.SetValue(LoVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
            7:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.HiCtl.SetValue(HiVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
        end;
    end;

    [RequestPageHandler]
    procedure SCRevHandler(var RP: TestRequestPage "NRY SCRev")
    begin
        L.Add('open: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        case Step of
            1:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.OK().Invoke();
                end;
            2:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.OK().Invoke();
                end;
            3:
                RP.Cancel().Invoke();
            4:
                RP.OK().Invoke();
            5:
                ;
            6:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.LoCtl.SetValue(LoVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
            7:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.HiCtl.SetValue(HiVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
        end;
    end;

    [RequestPageHandler]
    procedure SDHandler(var RP: TestRequestPage "NRY SD")
    begin
        L.Add('open: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        case Step of
            1:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.OK().Invoke();
                end;
            2:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.OK().Invoke();
                end;
            3:
                RP.Cancel().Invoke();
            4:
                RP.OK().Invoke();
            5:
                ;
            6:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.LoCtl.SetValue(LoVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
            7:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.HiCtl.SetValue(HiVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
        end;
    end;

    [RequestPageHandler]
    procedure SBothHandler(var RP: TestRequestPage "NRY SBoth")
    begin
        L.Add('open: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        case Step of
            1:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.OK().Invoke();
                end;
            2:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.OK().Invoke();
                end;
            3:
                RP.Cancel().Invoke();
            4:
                RP.OK().Invoke();
            5:
                ;
            6:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.LoCtl.SetValue(LoVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
            7:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.HiCtl.SetValue(HiVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
        end;
    end;

    [RequestPageHandler]
    procedure SIntHandler(var RP: TestRequestPage "NRY SInt")
    begin
        L.Add('open: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        case Step of
            1:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.OK().Invoke();
                end;
            2:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.OK().Invoke();
                end;
            3:
                RP.Cancel().Invoke();
            4:
                RP.OK().Invoke();
            5:
                ;
            6:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.LoCtl.SetValue(LoVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
            7:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.HiCtl.SetValue(HiVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
        end;
    end;

    [RequestPageHandler]
    procedure STwoCtlHandler(var RP: TestRequestPage "NRY STwoCtl")
    begin
        L.Add('open: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        case Step of
            1:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.OK().Invoke();
                end;
            2:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.OK().Invoke();
                end;
            3:
                RP.Cancel().Invoke();
            4:
                RP.OK().Invoke();
            5:
                ;
            6:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.LoCtl.SetValue(LoVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
            7:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.HiCtl.SetValue(HiVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
        end;
    end;

    [RequestPageHandler]
    procedure SFilesHandler(var RP: TestRequestPage "NRY SFiles")
    begin
        L.Add('open: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        case Step of
            1:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.OK().Invoke();
                end;
            2:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.OK().Invoke();
                end;
            3:
                RP.Cancel().Invoke();
            4:
                RP.OK().Invoke();
            5:
                ;
            6:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.LoCtl.SetValue(LoVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
            7:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.HiCtl.SetValue(HiVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
        end;
    end;

    [RequestPageHandler]
    procedure DHandler(var RP: TestRequestPage "NRY D")
    begin
        L.Add('open: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        case Step of
            1:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.OK().Invoke();
                end;
            2:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.OK().Invoke();
                end;
            3:
                RP.Cancel().Invoke();
            4:
                RP.OK().Invoke();
            5:
                ;
            6:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.LoCtl.SetValue(LoVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
            7:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.HiCtl.SetValue(HiVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
        end;
    end;

    [RequestPageHandler]
    procedure ESeedHandler(var RP: TestRequestPage "NRY ESeed")
    begin
        L.Add('open: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        case Step of
            1:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.OK().Invoke();
                end;
            2:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.OK().Invoke();
                end;
            3:
                RP.Cancel().Invoke();
            4:
                RP.OK().Invoke();
            5:
                ;
            6:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.LoCtl.SetValue(LoVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
            7:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.HiCtl.SetValue(HiVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
        end;
    end;

    [RequestPageHandler]
    procedure ASeedHandler(var RP: TestRequestPage "NRY ASeed")
    begin
        L.Add('open: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
        case Step of
            1:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.OK().Invoke();
                end;
            2:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.OK().Invoke();
                end;
            3:
                RP.Cancel().Invoke();
            4:
                RP.OK().Invoke();
            5:
                ;
            6:
                begin
                    RP.HiCtl.SetValue(HiVal);
                    RP.LoCtl.SetValue(LoVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
            7:
                begin
                    RP.LoCtl.SetValue(LoVal);
                    RP.HiCtl.SetValue(HiVal);
                    L.Add('set: hi=[' + RP.HiCtl.Value() + '] lo=[' + RP.LoCtl.Value() + ']');
                    RP.OK().Invoke();
                end;
        end;
    end;
}
