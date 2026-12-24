table 50100 "LT NC Result"
{
    DataPerCompany = false;
    fields
    {
        field(1; Shape; Code[50]) { }
        field(2; Answer; Text[2000]) { }
    }
}
table 50101 "LT NC Per Company"
{
    fields { field(1; K; Code[10]) { } field(2; V; Integer) { } }
}
table 50102 "LT NC Captioned"
{
    Caption = 'Other Words';
    fields { field(1; K; Code[10]) { } field(2; V; Integer) { } }
}
// Per-company install code: A/10 and B/20 in the session company, C/30 in "My Company".
codeunit 50103 "LT NC Seed"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Result: Record "LT NC Result";
        UserLogin: RecordRef;
    begin
        if CompanyName() <> 'CRONUS International Ltd.' then
            exit;
        UserLogin.Open(9008);
        Result.Shape := 'COMPANYCOUNT';
        Result.Answer := Format(UserLogin.Count() >= 0);
        Result.Insert();
        Seed(50101);
        Seed(50102);
    end;

    local procedure Seed(TableNo: Integer)
    begin
        Put(TableNo, '', 'A', 10);
        Put(TableNo, '', 'B', 20);
        Put(TableNo, 'My Company', 'C', 30);
    end;

    local procedure Put(TableNo: Integer; Company: Text[30]; Name: Code[10]; Number: Integer)
    var
        R: RecordRef;
    begin
        R.Open(TableNo);
        if Company <> '' then
            R.ChangeCompany(Company);
        R.Field(1).Value := Name;
        R.Field(2).Value := Number;
        R.Insert();
    end;
}
// Reads in a TryFunction; the answers of one shape are joined with '|'.
codeunit 50104 "LT NC Reads"
{
    var
        Answer: Text;

    procedure Save(Shape: Code[50])
    var
        Result: Record "LT NC Result";
    begin
        Result.Shape := Shape;
        Result.Answer := CopyStr(Answer, 1, MaxStrLen(Result.Answer));
        Result.Insert();
    end;

    procedure Add(TableNo: Integer; Via: Text; Company: Text; FirstKey: Code[10]; Op: Text)
    var
        Facts: Text;
    begin
        if not TryRef(TableNo, Via, Company, FirstKey, Op, Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Join(Facts);
    end;

    procedure AddRecord(Company: Text; FirstKey: Code[10]; Op: Text)
    var
        Facts: Text;
    begin
        if not TryRecord(Company, FirstKey, Op, Facts) then
            Facts := 'error: ' + GetLastErrorText();
        Join(Facts);
    end;

    procedure AddTemporary()
    var
        TempRow: Record "LT NC Per Company" temporary;
    begin
        Join(Format(TempRow.Count()));
    end;

    local procedure Join(Facts: Text)
    begin
        if Answer <> '' then
            Answer += '|';
        Answer += Facts;
    end;

    [TryFunction]
    local procedure TryRef(TableNo: Integer; Via: Text; Company: Text; FirstKey: Code[10]; Op: Text; var Facts: Text)
    var
        R: RecordRef;
        K: FieldRef;
        V: FieldRef;
        Id: RecordId;
        Found: Boolean;
        Step: Integer;
    begin
        if Via = 'named' then
            R.Open(TableNo, false, CopyStr(Company, 1, 30))
        else
            R.Open(TableNo);
        if Via = 'change' then
            R.ChangeCompany(CopyStr(Company, 1, 30));
        K := R.Field(1);
        if TableNo in [50101, 50102] then
            V := R.Field(2);
        case Op of
            'IsEmpty':
                Facts := Format(R.IsEmpty());
            'Count':
                Facts := Format(R.Count());
            'CountFiltered':
                begin
                    K.SetFilter('<>%1', 'A');
                    Facts := Format(R.Count());
                end;
            'CountOtherGuid':
                begin
                    K.SetRange(CreateGuid());
                    Facts := Format(R.Count());
                end;
            'FindFirst':
                begin
                    Found := R.FindFirst();
                    if TableNo = 9008 then
                        Facts := Format(Found)
                    else
                        Facts := Row(Found, K, V);
                end;
            'FindFirstFound':
                Facts := Format(R.FindFirst());
            'FindLast':
                begin
                    Found := R.FindLast();
                    Facts := Row(Found, K, V);
                end;
            'FindFirstChar':
                begin
                    Found := R.Find('-');
                    if TableNo = 9008 then
                        Facts := Format(Found)
                    else
                        Facts := Row(Found, K, V);
                end;
            'FindEquals', 'FindEqualsNone':
                begin
                    K.Value := FirstKey;
                    if Op = 'FindEqualsNone' then
                        K.Value := 'Z';
                    Found := R.Find('=');
                    Facts := Row(Found, K, V);
                end;
            'FindEqualsSame':
                Facts := Format(R.Find('='));
            'Get', 'GetNone':
                begin
                    K.Value := FirstKey;
                    if Op = 'GetNone' then
                        K.Value := 'Z';
                    Id := R.RecordId();
                    K.Value := '';
                    Found := R.Get(Id);
                    Facts := Row(Found, K, V);
                end;
            'GetSame':
                begin
                    Id := R.RecordId();
                    Facts := Format(R.Get(Id));
                end;
            'FindSetFound':
                Facts := Format(R.FindSet());
            'FindSet':
                begin
                    Found := R.FindSet();
                    Facts := Format(Found);
                    if Found then
                        repeat
                            Facts += ' ' + Format(K.Value()) + '/' + Format(V.Value());
                            Step := R.Next();
                            Facts += ' next=' + Format(Step);
                        until Step = 0;
                end;
        end;
    end;

    local procedure Row(Found: Boolean; K: FieldRef; V: FieldRef): Text
    begin
        exit(Format(Found) + ' ' + Format(K.Value()) + '/' + Format(V.Value()));
    end;

    [TryFunction]
    local procedure TryRecord(Company: Text; FirstKey: Code[10]; Op: Text; var Facts: Text)
    var
        R: Record "LT NC Per Company";
        Found: Boolean;
        Step: Integer;
    begin
        R.ChangeCompany(CopyStr(Company, 1, 30));
        case Op of
            'IsEmpty':
                Facts := Format(R.IsEmpty());
            'Count':
                Facts := Format(R.Count());
            'CountFiltered':
                begin
                    R.SetFilter(K, '<>%1', 'A');
                    Facts := Format(R.Count());
                end;
            'FindFirst':
                Found := R.FindFirst();
            'FindLast':
                Found := R.FindLast();
            'FindFirstChar':
                Found := R.Find('-');
            'FindLastChar':
                Found := R.Find('+');
            'FindEquals':
                begin
                    R.K := FirstKey;
                    Found := R.Find('=');
                end;
            'FindEqualsNone':
                begin
                    R.K := 'Z';
                    Found := R.Find('=');
                end;
            'Get':
                Found := R.Get(FirstKey);
            'GetNone':
                Found := R.Get('Z');
            'FindSetTrue':
                Facts := Format(R.FindSet(true));
            'NextTwo':
                begin
                    Facts := Format(R.FindSet());
                    Facts += ' ' + Format(R.Next(2));
                end;
            'CalcSums':
                begin
                    R.CalcSums(V);
                    Facts := Format(R.V);
                end;
            'FindSet':
                begin
                    Found := R.FindSet();
                    Facts := Format(Found);
                    if Found then
                        repeat
                            Facts += ' ' + Format(R.K) + '/' + Format(R.V);
                            Step := R.Next();
                            Facts += ' next=' + Format(Step);
                        until Step = 0;
                end;
            'Insert':
                begin
                    R.K := 'N';
                    R.Insert();
                    Facts := 'ok';
                end;
            'Modify':
                begin
                    R.K := FirstKey;
                    R.Modify();
                    Facts := 'ok';
                end;
            'DeleteAll':
                begin
                    R.SetRange(K, 'N');
                    R.DeleteAll();
                    Facts := 'ok';
                end;
        end;
        if Facts = '' then
            Facts := Format(Found) + ' ' + Format(R.K) + '/' + Format(R.V);
    end;
}
codeunit 50110 "LT NC S50110"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50101, 'open', '', 'A', 'IsEmpty');
        Reads.Save('BLANKAPPISEMPTY');
    end;
}
codeunit 50111 "LT NC S50111"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50101, 'named', 'CRONUS International Ltd.', 'A', 'IsEmpty');
        Reads.Add(50101, 'change', 'CRONUS International Ltd.', 'A', 'IsEmpty');
        Reads.Add(50101, 'named', 'My Company', 'C', 'IsEmpty');
        Reads.Add(50101, 'change', 'My Company', 'C', 'IsEmpty');
        Reads.Save('NAMEDAPPISEMPTY');
    end;
}
codeunit 50112 "LT NC S50112"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50102, 'open', '', 'A', 'IsEmpty');
        Reads.Save('BLANKCAPTIONISEMPTY');
    end;
}
codeunit 50113 "LT NC S50113"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50102, 'named', 'CRONUS International Ltd.', 'A', 'IsEmpty');
        Reads.Add(50102, 'change', 'CRONUS International Ltd.', 'A', 'IsEmpty');
        Reads.Add(50102, 'named', 'My Company', 'C', 'IsEmpty');
        Reads.Add(50102, 'change', 'My Company', 'C', 'IsEmpty');
        Reads.Save('NAMEDCAPTIONISEMPTY');
    end;
}
codeunit 50114 "LT NC S50114"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.AddRecord('CRONUS International Ltd.', 'A', 'IsEmpty');
        Reads.AddRecord('My Company', 'C', 'IsEmpty');
        Reads.Save('NAMEDRECORDISEMPTY');
    end;
}
codeunit 50115 "LT NC S50115"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50101, 'open', '', 'A', 'Count');
        Reads.Save('BLANKAPPCOUNT');
    end;
}
codeunit 50116 "LT NC S50116"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50101, 'named', 'CRONUS International Ltd.', 'A', 'Count');
        Reads.Add(50101, 'change', 'CRONUS International Ltd.', 'A', 'Count');
        Reads.Add(50101, 'named', 'My Company', 'C', 'Count');
        Reads.Add(50101, 'change', 'My Company', 'C', 'Count');
        Reads.Save('NAMEDAPPCOUNT');
    end;
}
codeunit 50117 "LT NC S50117"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50102, 'open', '', 'A', 'Count');
        Reads.Save('BLANKCAPTIONCOUNT');
    end;
}
codeunit 50118 "LT NC S50118"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50102, 'named', 'CRONUS International Ltd.', 'A', 'Count');
        Reads.Add(50102, 'change', 'CRONUS International Ltd.', 'A', 'Count');
        Reads.Add(50102, 'named', 'My Company', 'C', 'Count');
        Reads.Add(50102, 'change', 'My Company', 'C', 'Count');
        Reads.Save('NAMEDCAPTIONCOUNT');
    end;
}
codeunit 50119 "LT NC S50119"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.AddRecord('CRONUS International Ltd.', 'A', 'Count');
        Reads.AddRecord('My Company', 'C', 'Count');
        Reads.Save('NAMEDRECORDCOUNT');
    end;
}
codeunit 50120 "LT NC S50120"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50101, 'open', '', 'A', 'CountFiltered');
        Reads.Save('BLANKAPPCOUNTFILTERED');
    end;
}
codeunit 50121 "LT NC S50121"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50101, 'named', 'CRONUS International Ltd.', 'A', 'CountFiltered');
        Reads.Add(50101, 'change', 'CRONUS International Ltd.', 'A', 'CountFiltered');
        Reads.Add(50101, 'named', 'My Company', 'C', 'CountFiltered');
        Reads.Add(50101, 'change', 'My Company', 'C', 'CountFiltered');
        Reads.Save('NAMEDAPPCOUNTFILTERED');
    end;
}
codeunit 50122 "LT NC S50122"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50102, 'open', '', 'A', 'CountFiltered');
        Reads.Save('BLANKCAPTIONCOUNTFILTERED');
    end;
}
codeunit 50123 "LT NC S50123"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50102, 'named', 'CRONUS International Ltd.', 'A', 'CountFiltered');
        Reads.Add(50102, 'change', 'CRONUS International Ltd.', 'A', 'CountFiltered');
        Reads.Add(50102, 'named', 'My Company', 'C', 'CountFiltered');
        Reads.Add(50102, 'change', 'My Company', 'C', 'CountFiltered');
        Reads.Save('NAMEDCAPTIONCOUNTFILTERED');
    end;
}
codeunit 50124 "LT NC S50124"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.AddRecord('CRONUS International Ltd.', 'A', 'CountFiltered');
        Reads.AddRecord('My Company', 'C', 'CountFiltered');
        Reads.Save('NAMEDRECORDCOUNTFILTERED');
    end;
}
codeunit 50125 "LT NC S50125"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50101, 'open', '', 'A', 'FindFirst');
        Reads.Save('BLANKAPPFINDFIRST');
    end;
}
codeunit 50126 "LT NC S50126"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50101, 'named', 'CRONUS International Ltd.', 'A', 'FindFirst');
        Reads.Add(50101, 'change', 'CRONUS International Ltd.', 'A', 'FindFirst');
        Reads.Add(50101, 'named', 'My Company', 'C', 'FindFirst');
        Reads.Add(50101, 'change', 'My Company', 'C', 'FindFirst');
        Reads.Save('NAMEDAPPFINDFIRST');
    end;
}
codeunit 50127 "LT NC S50127"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50102, 'open', '', 'A', 'FindFirst');
        Reads.Save('BLANKCAPTIONFINDFIRST');
    end;
}
codeunit 50128 "LT NC S50128"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50102, 'named', 'CRONUS International Ltd.', 'A', 'FindFirst');
        Reads.Add(50102, 'change', 'CRONUS International Ltd.', 'A', 'FindFirst');
        Reads.Add(50102, 'named', 'My Company', 'C', 'FindFirst');
        Reads.Add(50102, 'change', 'My Company', 'C', 'FindFirst');
        Reads.Save('NAMEDCAPTIONFINDFIRST');
    end;
}
codeunit 50129 "LT NC S50129"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.AddRecord('CRONUS International Ltd.', 'A', 'FindFirst');
        Reads.AddRecord('My Company', 'C', 'FindFirst');
        Reads.Save('NAMEDRECORDFINDFIRST');
    end;
}
codeunit 50130 "LT NC S50130"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50101, 'open', '', 'A', 'FindLast');
        Reads.Save('BLANKAPPFINDLAST');
    end;
}
codeunit 50131 "LT NC S50131"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50101, 'named', 'CRONUS International Ltd.', 'A', 'FindLast');
        Reads.Add(50101, 'change', 'CRONUS International Ltd.', 'A', 'FindLast');
        Reads.Add(50101, 'named', 'My Company', 'C', 'FindLast');
        Reads.Add(50101, 'change', 'My Company', 'C', 'FindLast');
        Reads.Save('NAMEDAPPFINDLAST');
    end;
}
codeunit 50132 "LT NC S50132"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50102, 'open', '', 'A', 'FindLast');
        Reads.Save('BLANKCAPTIONFINDLAST');
    end;
}
codeunit 50133 "LT NC S50133"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50102, 'named', 'CRONUS International Ltd.', 'A', 'FindLast');
        Reads.Add(50102, 'change', 'CRONUS International Ltd.', 'A', 'FindLast');
        Reads.Add(50102, 'named', 'My Company', 'C', 'FindLast');
        Reads.Add(50102, 'change', 'My Company', 'C', 'FindLast');
        Reads.Save('NAMEDCAPTIONFINDLAST');
    end;
}
codeunit 50134 "LT NC S50134"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.AddRecord('CRONUS International Ltd.', 'A', 'FindLast');
        Reads.AddRecord('My Company', 'C', 'FindLast');
        Reads.Save('NAMEDRECORDFINDLAST');
    end;
}
codeunit 50135 "LT NC S50135"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50101, 'open', '', 'A', 'FindFirstChar');
        Reads.Save('BLANKAPPFINDFIRSTCHAR');
    end;
}
codeunit 50136 "LT NC S50136"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50101, 'named', 'CRONUS International Ltd.', 'A', 'FindFirstChar');
        Reads.Add(50101, 'change', 'CRONUS International Ltd.', 'A', 'FindFirstChar');
        Reads.Add(50101, 'named', 'My Company', 'C', 'FindFirstChar');
        Reads.Add(50101, 'change', 'My Company', 'C', 'FindFirstChar');
        Reads.Save('NAMEDAPPFINDFIRSTCHAR');
    end;
}
codeunit 50137 "LT NC S50137"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50102, 'open', '', 'A', 'FindFirstChar');
        Reads.Save('BLANKCAPTIONFINDFIRSTCHAR');
    end;
}
codeunit 50138 "LT NC S50138"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50102, 'named', 'CRONUS International Ltd.', 'A', 'FindFirstChar');
        Reads.Add(50102, 'change', 'CRONUS International Ltd.', 'A', 'FindFirstChar');
        Reads.Add(50102, 'named', 'My Company', 'C', 'FindFirstChar');
        Reads.Add(50102, 'change', 'My Company', 'C', 'FindFirstChar');
        Reads.Save('NAMEDCAPTIONFINDFIRSTCHAR');
    end;
}
codeunit 50139 "LT NC S50139"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.AddRecord('CRONUS International Ltd.', 'A', 'FindFirstChar');
        Reads.AddRecord('My Company', 'C', 'FindFirstChar');
        Reads.Save('NAMEDRECORDFINDFIRSTCHAR');
    end;
}
codeunit 50140 "LT NC S50140"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50101, 'open', '', 'A', 'FindEquals');
        Reads.Save('BLANKAPPFINDEQUALS');
    end;
}
codeunit 50141 "LT NC S50141"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50101, 'named', 'CRONUS International Ltd.', 'A', 'FindEquals');
        Reads.Add(50101, 'change', 'CRONUS International Ltd.', 'A', 'FindEquals');
        Reads.Add(50101, 'named', 'My Company', 'C', 'FindEquals');
        Reads.Add(50101, 'change', 'My Company', 'C', 'FindEquals');
        Reads.Save('NAMEDAPPFINDEQUALS');
    end;
}
codeunit 50142 "LT NC S50142"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50102, 'open', '', 'A', 'FindEquals');
        Reads.Save('BLANKCAPTIONFINDEQUALS');
    end;
}
codeunit 50143 "LT NC S50143"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50102, 'named', 'CRONUS International Ltd.', 'A', 'FindEquals');
        Reads.Add(50102, 'change', 'CRONUS International Ltd.', 'A', 'FindEquals');
        Reads.Add(50102, 'named', 'My Company', 'C', 'FindEquals');
        Reads.Add(50102, 'change', 'My Company', 'C', 'FindEquals');
        Reads.Save('NAMEDCAPTIONFINDEQUALS');
    end;
}
codeunit 50144 "LT NC S50144"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.AddRecord('CRONUS International Ltd.', 'A', 'FindEquals');
        Reads.AddRecord('My Company', 'C', 'FindEquals');
        Reads.Save('NAMEDRECORDFINDEQUALS');
    end;
}
codeunit 50145 "LT NC S50145"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50101, 'open', '', 'A', 'FindEqualsNone');
        Reads.Save('BLANKAPPFINDEQUALSNONE');
    end;
}
codeunit 50146 "LT NC S50146"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50101, 'named', 'CRONUS International Ltd.', 'A', 'FindEqualsNone');
        Reads.Add(50101, 'change', 'CRONUS International Ltd.', 'A', 'FindEqualsNone');
        Reads.Add(50101, 'named', 'My Company', 'C', 'FindEqualsNone');
        Reads.Add(50101, 'change', 'My Company', 'C', 'FindEqualsNone');
        Reads.Save('NAMEDAPPFINDEQUALSNONE');
    end;
}
codeunit 50147 "LT NC S50147"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50102, 'open', '', 'A', 'FindEqualsNone');
        Reads.Save('BLANKCAPTIONFINDEQUALSNONE');
    end;
}
codeunit 50148 "LT NC S50148"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50102, 'named', 'CRONUS International Ltd.', 'A', 'FindEqualsNone');
        Reads.Add(50102, 'change', 'CRONUS International Ltd.', 'A', 'FindEqualsNone');
        Reads.Add(50102, 'named', 'My Company', 'C', 'FindEqualsNone');
        Reads.Add(50102, 'change', 'My Company', 'C', 'FindEqualsNone');
        Reads.Save('NAMEDCAPTIONFINDEQUALSNONE');
    end;
}
codeunit 50149 "LT NC S50149"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.AddRecord('CRONUS International Ltd.', 'A', 'FindEqualsNone');
        Reads.AddRecord('My Company', 'C', 'FindEqualsNone');
        Reads.Save('NAMEDRECORDFINDEQUALSNONE');
    end;
}
codeunit 50150 "LT NC S50150"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50101, 'open', '', 'A', 'Get');
        Reads.Save('BLANKAPPGET');
    end;
}
codeunit 50151 "LT NC S50151"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50101, 'named', 'CRONUS International Ltd.', 'A', 'Get');
        Reads.Add(50101, 'change', 'CRONUS International Ltd.', 'A', 'Get');
        Reads.Add(50101, 'named', 'My Company', 'C', 'Get');
        Reads.Add(50101, 'change', 'My Company', 'C', 'Get');
        Reads.Save('NAMEDAPPGET');
    end;
}
codeunit 50152 "LT NC S50152"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50102, 'open', '', 'A', 'Get');
        Reads.Save('BLANKCAPTIONGET');
    end;
}
codeunit 50153 "LT NC S50153"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50102, 'named', 'CRONUS International Ltd.', 'A', 'Get');
        Reads.Add(50102, 'change', 'CRONUS International Ltd.', 'A', 'Get');
        Reads.Add(50102, 'named', 'My Company', 'C', 'Get');
        Reads.Add(50102, 'change', 'My Company', 'C', 'Get');
        Reads.Save('NAMEDCAPTIONGET');
    end;
}
codeunit 50154 "LT NC S50154"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.AddRecord('CRONUS International Ltd.', 'A', 'Get');
        Reads.AddRecord('My Company', 'C', 'Get');
        Reads.Save('NAMEDRECORDGET');
    end;
}
codeunit 50155 "LT NC S50155"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50101, 'open', '', 'A', 'GetNone');
        Reads.Save('BLANKAPPGETNONE');
    end;
}
codeunit 50156 "LT NC S50156"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50101, 'named', 'CRONUS International Ltd.', 'A', 'GetNone');
        Reads.Add(50101, 'change', 'CRONUS International Ltd.', 'A', 'GetNone');
        Reads.Add(50101, 'named', 'My Company', 'C', 'GetNone');
        Reads.Add(50101, 'change', 'My Company', 'C', 'GetNone');
        Reads.Save('NAMEDAPPGETNONE');
    end;
}
codeunit 50157 "LT NC S50157"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50102, 'open', '', 'A', 'GetNone');
        Reads.Save('BLANKCAPTIONGETNONE');
    end;
}
codeunit 50158 "LT NC S50158"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50102, 'named', 'CRONUS International Ltd.', 'A', 'GetNone');
        Reads.Add(50102, 'change', 'CRONUS International Ltd.', 'A', 'GetNone');
        Reads.Add(50102, 'named', 'My Company', 'C', 'GetNone');
        Reads.Add(50102, 'change', 'My Company', 'C', 'GetNone');
        Reads.Save('NAMEDCAPTIONGETNONE');
    end;
}
codeunit 50159 "LT NC S50159"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.AddRecord('CRONUS International Ltd.', 'A', 'GetNone');
        Reads.AddRecord('My Company', 'C', 'GetNone');
        Reads.Save('NAMEDRECORDGETNONE');
    end;
}
codeunit 50160 "LT NC S50160"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50101, 'open', '', 'A', 'FindSet');
        Reads.Save('BLANKAPPFINDSET');
    end;
}
codeunit 50161 "LT NC S50161"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50101, 'named', 'CRONUS International Ltd.', 'A', 'FindSet');
        Reads.Add(50101, 'change', 'CRONUS International Ltd.', 'A', 'FindSet');
        Reads.Add(50101, 'named', 'My Company', 'C', 'FindSet');
        Reads.Add(50101, 'change', 'My Company', 'C', 'FindSet');
        Reads.Save('NAMEDAPPFINDSET');
    end;
}
codeunit 50162 "LT NC S50162"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50102, 'open', '', 'A', 'FindSet');
        Reads.Save('BLANKCAPTIONFINDSET');
    end;
}
codeunit 50163 "LT NC S50163"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50102, 'named', 'CRONUS International Ltd.', 'A', 'FindSet');
        Reads.Add(50102, 'change', 'CRONUS International Ltd.', 'A', 'FindSet');
        Reads.Add(50102, 'named', 'My Company', 'C', 'FindSet');
        Reads.Add(50102, 'change', 'My Company', 'C', 'FindSet');
        Reads.Save('NAMEDCAPTIONFINDSET');
    end;
}
codeunit 50164 "LT NC S50164"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.AddRecord('CRONUS International Ltd.', 'A', 'FindSet');
        Reads.AddRecord('My Company', 'C', 'FindSet');
        Reads.Save('NAMEDRECORDFINDSET');
    end;
}
codeunit 50165 "LT NC S50165"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(9008, 'open', '', '', 'IsEmpty');
        Reads.Save('BLANKUSERLOGINISEMPTY');
    end;
}
codeunit 50166 "LT NC S50166"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(9008, 'named', 'CRONUS International Ltd.', '', 'IsEmpty');
        Reads.Add(9008, 'change', 'CRONUS International Ltd.', '', 'IsEmpty');
        Reads.Add(9008, 'named', 'My Company', '', 'IsEmpty');
        Reads.Add(9008, 'change', 'My Company', '', 'IsEmpty');
        Reads.Save('NAMEDUSERLOGINISEMPTY');
    end;
}
codeunit 50167 "LT NC S50167"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(9008, 'open', '', '', 'Count');
        Reads.Save('BLANKUSERLOGINCOUNT');
    end;
}
codeunit 50168 "LT NC S50168"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(9008, 'named', 'CRONUS International Ltd.', '', 'Count');
        Reads.Add(9008, 'change', 'CRONUS International Ltd.', '', 'Count');
        Reads.Add(9008, 'named', 'My Company', '', 'Count');
        Reads.Add(9008, 'change', 'My Company', '', 'Count');
        Reads.Save('NAMEDUSERLOGINCOUNT');
    end;
}
codeunit 50169 "LT NC S50169"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(9008, 'open', '', '', 'CountOtherGuid');
        Reads.Save('BLANKUSERLOGINCOUNTOTHERGUID');
    end;
}
codeunit 50170 "LT NC S50170"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(9008, 'named', 'CRONUS International Ltd.', '', 'CountOtherGuid');
        Reads.Add(9008, 'change', 'CRONUS International Ltd.', '', 'CountOtherGuid');
        Reads.Add(9008, 'named', 'My Company', '', 'CountOtherGuid');
        Reads.Add(9008, 'change', 'My Company', '', 'CountOtherGuid');
        Reads.Save('NAMEDUSERLOGINCOUNTOTHERGUID');
    end;
}
codeunit 50171 "LT NC S50171"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(9008, 'open', '', '', 'FindFirst');
        Reads.Save('BLANKUSERLOGINFINDFIRST');
    end;
}
codeunit 50172 "LT NC S50172"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(9008, 'named', 'CRONUS International Ltd.', '', 'FindFirst');
        Reads.Add(9008, 'change', 'CRONUS International Ltd.', '', 'FindFirst');
        Reads.Add(9008, 'named', 'My Company', '', 'FindFirst');
        Reads.Add(9008, 'change', 'My Company', '', 'FindFirst');
        Reads.Save('NAMEDUSERLOGINFINDFIRST');
    end;
}
codeunit 50173 "LT NC S50173"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(9008, 'open', '', '', 'FindEqualsSame');
        Reads.Save('BLANKUSERLOGINFINDEQUALSSAME');
    end;
}
codeunit 50174 "LT NC S50174"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(9008, 'named', 'CRONUS International Ltd.', '', 'FindEqualsSame');
        Reads.Add(9008, 'change', 'CRONUS International Ltd.', '', 'FindEqualsSame');
        Reads.Add(9008, 'named', 'My Company', '', 'FindEqualsSame');
        Reads.Add(9008, 'change', 'My Company', '', 'FindEqualsSame');
        Reads.Save('NAMEDUSERLOGINFINDEQUALSSAME');
    end;
}
codeunit 50175 "LT NC S50175"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(9008, 'open', '', '', 'FindFirstChar');
        Reads.Save('BLANKUSERLOGINFINDFIRSTCHAR');
    end;
}
codeunit 50176 "LT NC S50176"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(9008, 'named', 'CRONUS International Ltd.', '', 'FindFirstChar');
        Reads.Add(9008, 'change', 'CRONUS International Ltd.', '', 'FindFirstChar');
        Reads.Add(9008, 'named', 'My Company', '', 'FindFirstChar');
        Reads.Add(9008, 'change', 'My Company', '', 'FindFirstChar');
        Reads.Save('NAMEDUSERLOGINFINDFIRSTCHAR');
    end;
}
codeunit 50177 "LT NC S50177"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(9008, 'open', '', '', 'GetSame');
        Reads.Save('BLANKUSERLOGINGETSAME');
    end;
}
codeunit 50178 "LT NC S50178"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(9008, 'named', 'CRONUS International Ltd.', '', 'GetSame');
        Reads.Add(9008, 'change', 'CRONUS International Ltd.', '', 'GetSame');
        Reads.Add(9008, 'named', 'My Company', '', 'GetSame');
        Reads.Add(9008, 'change', 'My Company', '', 'GetSame');
        Reads.Save('NAMEDUSERLOGINGETSAME');
    end;
}
codeunit 50179 "LT NC S50179"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(9008, 'open', '', '', 'FindSetFound');
        Reads.Save('BLANKUSERLOGINFINDSETFOUND');
    end;
}
codeunit 50180 "LT NC S50180"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(9008, 'named', 'CRONUS International Ltd.', '', 'FindSetFound');
        Reads.Add(9008, 'change', 'CRONUS International Ltd.', '', 'FindSetFound');
        Reads.Add(9008, 'named', 'My Company', '', 'FindSetFound');
        Reads.Add(9008, 'change', 'My Company', '', 'FindSetFound');
        Reads.Save('NAMEDUSERLOGINFINDSETFOUND');
    end;
}
codeunit 50181 "LT NC S50181"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50, 'named', 'CRONUS International Ltd.', '', 'IsEmpty');
        Reads.Save('NAMEDACCOUNTINGPERIODISEMPTY');
    end;
}
codeunit 50182 "LT NC S50182"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50, 'named', 'CRONUS International Ltd.', '', 'Count');
        Reads.Save('NAMEDACCOUNTINGPERIODCOUNT');
    end;
}
codeunit 50183 "LT NC S50183"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(50, 'named', 'CRONUS International Ltd.', '', 'FindFirstFound');
        Reads.Save('NAMEDACCOUNTINGPERIODFINDFIRST');
    end;
}
codeunit 50184 "LT NC S50184"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(308, 'named', 'CRONUS International Ltd.', '', 'IsEmpty');
        Reads.Save('NAMEDNOSERIESISEMPTY');
    end;
}
codeunit 50185 "LT NC S50185"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(308, 'named', 'CRONUS International Ltd.', '', 'Count');
        Reads.Save('NAMEDNOSERIESCOUNT');
    end;
}
codeunit 50186 "LT NC S50186"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.Add(308, 'named', 'CRONUS International Ltd.', '', 'FindFirstFound');
        Reads.Save('NAMEDNOSERIESFINDFIRST');
    end;
}
codeunit 50187 "LT NC S50187"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.AddRecord('CRONUS International Ltd.', 'A', 'FindLastChar');
        Reads.Save('UNMEASUREDFINDLASTCHAR');
    end;
}
codeunit 50188 "LT NC S50188"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.AddRecord('CRONUS International Ltd.', 'A', 'FindSetTrue');
        Reads.Save('UNMEASUREDFINDSETTRUE');
    end;
}
codeunit 50189 "LT NC S50189"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.AddRecord('CRONUS International Ltd.', 'A', 'NextTwo');
        Reads.Save('UNMEASUREDNEXTTWO');
    end;
}
codeunit 50190 "LT NC S50190"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.AddRecord('CRONUS International Ltd.', 'A', 'CalcSums');
        Reads.Save('UNMEASUREDCALCSUMS');
    end;
}
codeunit 50191 "LT NC S50191"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.AddRecord('CRONUS International Ltd.', 'A', 'Insert');
        Reads.Save('UNMEASUREDINSERT');
    end;
}
codeunit 50192 "LT NC S50192"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.AddRecord('CRONUS International Ltd.', 'A', 'Modify');
        Reads.Save('UNMEASUREDMODIFY');
    end;
}
codeunit 50193 "LT NC S50193"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.AddRecord('CRONUS International Ltd.', 'A', 'DeleteAll');
        Reads.Save('UNMEASUREDDELETEALL');
    end;
}
codeunit 50194 "LT NC S50194"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Reads: Codeunit "LT NC Reads";
    begin
        Reads.AddTemporary();
        Reads.Save('TEMPORARYCOUNT');
    end;
}
