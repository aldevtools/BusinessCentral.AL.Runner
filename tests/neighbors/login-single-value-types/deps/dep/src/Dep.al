table 50100 "TY Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Txt; Text[30]) { }
        field(3; B; Blob) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

enum 50101 "TY Enum"
{
    Extensible = true;
    value(0; Zero) { }
    value(1; One) { }
    value(2; Two) { }
}

interface "TY Face"
{
    procedure Touch();
    procedure Count(): Integer;
}

codeunit 50102 "TY Face Single" implements "TY Face"
{
    SingleInstance = true;

    var
        N: Integer;

    procedure Touch()
    begin
        N += 1;
    end;

    procedure Count(): Integer
    begin
        exit(N);
    end;
}

codeunit 50103 "TY Face Normal" implements "TY Face"
{
    var
        N: Integer;

    procedure Touch()
    begin
        N += 1;
    end;

    procedure Count(): Integer
    begin
        exit(N);
    end;
}

codeunit 50104 "TY Help"
{
    var
        N: Integer;

    procedure Touch()
    begin
        N += 1;
    end;

    procedure Count(): Integer
    begin
        exit(N);
    end;
}

codeunit 50105 "TY Single"
{
    SingleInstance = true;

    var
        N: Integer;

    procedure Touch()
    begin
        N += 1;
    end;

    procedure Count(): Integer
    begin
        exit(N);
    end;
}

codeunit 50106 "TY Hold"
{
    SingleInstance = true;

    var
        Filled: Boolean;
        FillSession: Integer;
        Df: DateFormula;
        Ch: Char;
        By: Byte;
        ArrT: array[3] of Text;
        ArrI: array[3] of Integer;
        LstI: List of [Integer];
        LstC: List of [Code[10]];
        LstG: List of [Guid];
        LstT: List of [Text];
        DictT: Dictionary of [Text, Text];
        DictL: Dictionary of [Integer, List of [Text]];
        DictB: Dictionary of [Integer, Boolean];
        DictC: Dictionary of [Code[20], Decimal];
        Tb: TextBuilder;
        Bt: BigText;
        J: JsonObject;
        Ja: JsonArray;
        Jt: JsonToken;
        JtIn: JsonToken;
        Xml: XmlDocument;
        Http: HttpClient;
        Rid: RecordId;
        Rr: RecordRef;
        RrShut: RecordRef;
        Fr: FieldRef;
        Row: Record "TY Row";
        Tmp: Record "TY Row" temporary;
        TmpB: Record "TY Row" temporary;
        Help: Codeunit "TY Help";
        Single: Codeunit "TY Single";
        FaceS: Interface "TY Face";
        FaceN: Interface "TY Face";
        VarT: Variant;
        VarR: Variant;
        Secret: SecretText;
        Ins: InStream;
        Dec: Decimal;
        Big: BigInteger;
        Cod: Code[10];
        Txt20: Text[20];
        Dat: Date;
        Tim: Time;
        Dtm: DateTime;
        Dur: Duration;
        Gd: Guid;
        Opt: Option A,B,C;
        En: Enum "TY Enum";

    procedure IsFilled(): Boolean
    begin
        exit(Filled);
    end;

    procedure Fill()
    var
        FS: Codeunit "TY Face Single";
        FN: Codeunit "TY Face Normal";
        Stored: Record "TY Row";
        Sub: List of [Text];
        Child: JsonObject;
        Os: OutStream;
        I: Integer;
    begin
        FillSession := SessionId();
        Evaluate(Df, '<1M+2D>');
        Ch := 'Z';
        By := 200;
        ArrT[1] := 'a1';
        ArrT[3] := 'a3';
        ArrI[1] := 11;
        ArrI[3] := 33;
        LstI.Add(7);
        LstI.Add(8);
        LstC.Add('C1');
        LstG.Add('{00000000-0000-0000-0000-000000000007}');
        LstT.Add('t1');
        DictT.Add('k', 'v');
        Sub.Add('s1');
        DictL.Add(1, Sub);
        DictB.Add(1, true);
        DictC.Add('C', 2.5);
        Tb.Append('tb');
        Bt.AddText('big');
        J.Add('k', 1);
        J.Add('o', Child);
        J.Get('o', JtIn);
        Ja.Add(5);
        Ja.Get(0, Jt);
        Xml := XmlDocument.Create();
        Xml.Add(XmlElement.Create('r'));
        Http.SetBaseAddress('https://example.com/');
        Stored.SetRange("No.", SessionId());
        if CompanyName() <> '' then begin
            Stored.DeleteAll();
            Stored.Init();
            Stored."No." := SessionId();
            Stored.Txt := 'stored';
            Stored.Insert();
        end;
        Row.SetRange("No.", SessionId());
        if Row.FindFirst() then;
        Rid := Row.RecordId();
        Rr.Open(Database::"TY Row");
        Rr.Field(1).SetRange(SessionId());
        if Rr.FindFirst() then;
        RrShut.Open(Database::"TY Row");
        RrShut.Close();
        Fr := Rr.Field(2);
        for I := 1 to 3 do begin
            Tmp.Init();
            Tmp."No." := I;
            Tmp.Txt := 't' + Format(I);
            Tmp.Insert();
        end;
        Tmp.Get(2);
        Tmp.SetRange("No.", 1, 3);
        TmpB.Init();
        TmpB."No." := 1;
        TmpB.B.CreateOutStream(Os);
        Os.WriteText('blobtext');
        TmpB.Insert();
        Help.Touch();
        Single.Touch();
        FaceS := FS;
        FaceS.Touch();
        FaceN := FN;
        FaceN.Touch();
        VarT := 'vtext';
        VarR := Tmp;
        Secret := SecretStrSubstNo('sx');
        TmpB.B.CreateInStream(Ins);
        Dec := 1.5;
        Big := 12;
        Cod := 'CODE1';
        Txt20 := 'twenty';
        Dat := DMY2Date(2, 1, 2020);
        Tim := 120000T;
        Dtm := CreateDateTime(Dat, Tim);
        Dur := 5000;
        Evaluate(Gd, '{00000000-0000-0000-0000-000000000007}');
        Opt := Opt::B;
        En := "TY Enum"::Two;
        Filled := true;
    end;

    procedure Change()
    var
        Sub: List of [Text];
        Os: OutStream;
    begin
        Evaluate(Df, '<1Y>');
        Ch := 'Q';
        By := 201;
        ArrT[2] := 'a2';
        ArrI[2] := 22;
        LstI.Add(9);
        LstC.Add('C2');
        LstG.Add('{00000000-0000-0000-0000-000000000008}');
        LstT.Add('t2');
        DictT.Add('k2', 'v2');
        Sub := DictL.Get(1);
        Sub.Add('s2');
        DictB.Add(2, false);
        DictC.Add('D', 3);
        Tb.Append('+');
        Bt.AddText('+');
        J.Replace('k', 2);
        JtIn.AsObject().Add('in', 1);
        Ja.Add(6);
        AddChild();
        Http.SetBaseAddress('https://example.org/');
        Rr.Field(2).Value := 'rrchanged';
        Tmp.Init();
        Tmp."No." := 4;
        Tmp.Insert();
        Tmp.Get(3);
        Tmp.SetRange("No.", 1, 4);
        Clear(TmpB.B);
        TmpB.B.CreateOutStream(Os);
        Os.WriteText('blob2');
        TmpB.Modify();
        Help.Touch();
        Single.Touch();
        FaceS.Touch();
        FaceN.Touch();
        VarT := 'vtext2';
        Clear(Secret);
        Dec += 1;
        Big += 1;
        Cod := 'CODE2';
        Txt20 := 'twenty2';
        Dat := Dat + 1;
        Tim := 130000T;
        Dtm := Dtm + 1000;
        Dur += 1;
        Evaluate(Gd, '{00000000-0000-0000-0000-000000000009}');
        Opt := Opt::C;
        En := "TY Enum"::One;
    end;

    local procedure AddChild()
    var
        Root: XmlElement;
    begin
        Xml.GetRoot(Root);
        Root.Add(XmlElement.Create('c'));
    end;

    procedure ReadStream(): Text
    var
        T: Text;
        Before: Boolean;
    begin
        Before := Ins.EOS();
        Ins.ReadText(T);
        exit(Format(Before) + '/' + T + '/' + Format(Ins.EOS()));
    end;

    procedure StepTmp(): Text
    var
        Steps: Integer;
    begin
        Steps := Tmp.Next();
        exit(Format(Steps) + '/' + Format(Tmp."No."));
    end;

    // The RecordRef's buffer changes after the login took its FieldRef: the FieldRef reads the new one.
    procedure MoveRef(): Text
    begin
        Rr.Init();
        exit(Format(Fr.Value()));
    end;

    procedure Part(Name: Text): Text
    var
        K: Text;
        T: Text;
        G: Guid;
        C: Code[10];
        C20: Code[20];
        I: Integer;
        Sub: List of [Text];
        Root: XmlElement;
        Token: JsonToken;
        VRow: Record "TY Row" temporary;
        BIns: InStream;
    begin
        case Name of
            'filled':
                exit(Format(Filled) + '/' + Format(FillSession = SessionId()));
            'dateformula':
                exit(Format(Df));
            'char':
                begin
                    I := Ch;
                    exit(Format(I));
                end;
            'byte':
                begin
                    I := By;
                    exit(Format(I));
                end;
            'arrText':
                exit(ArrT[1] + ',' + ArrT[2] + ',' + ArrT[3]);
            'arrInt':
                exit(Format(ArrI[1]) + ',' + Format(ArrI[2]) + ',' + Format(ArrI[3]));
            'listInt':
                foreach I in LstI do
                    K += Format(I) + ',';
            'listCode':
                foreach C in LstC do
                    K += C + ',';
            'listGuid':
                foreach G in LstG do
                    K += Format(G) + ',';
            'listText':
                foreach T in LstT do
                    K += T + ',';
            'dictText':
                foreach T in DictT.Keys() do
                    K += T + '=' + DictT.Get(T) + ',';
            'dictList':
                begin
                    Sub := DictL.Get(1);
                    foreach T in Sub do
                        K += T + ',';
                end;
            'dictBool':
                foreach I in DictB.Keys() do
                    K += Format(I) + '=' + Format(DictB.Get(I)) + ',';
            'dictCode':
                foreach C20 in DictC.Keys() do
                    K += C20 + '=' + Format(DictC.Get(C20), 0, 9) + ',';
            'textbuilder':
                exit(Tb.ToText());
            'bigtext':
                Bt.GetSubText(K, 1);
            'jsonobject':
                begin
                    J.Get('k', Token);
                    K := Token.AsValue().AsText();
                end;
            'jsonarray':
                Ja.WriteTo(K);
            'jsontoken':
                exit(Jt.AsValue().AsText());
            'jsontokenIntoObject':
                JtIn.WriteTo(K);
            'xml':
                begin
                    Xml.GetRoot(Root);
                    exit(Root.Name() + '/' + Format(Root.GetChildElements().Count()));
                end;
            'http':
                exit(Http.GetBaseAddress());
            'recordid':
                exit(Format(Rid.TableNo()) + '/' + Format(Rid = Row.RecordId()));
            'record':
                exit(Row.Txt + '/' + Format(Row."No." = SessionId()) + '/' + Format(Row.GetFilters() <> ''));
            'recordref':
                exit(Format(Rr.Number()) + '/' + Format(Rr.Field(2).Value()) + '/' + Format(Rr.GetFilters() <> ''));
            'recordrefShut':
                exit(Format(RrShut.Number()));
            'fieldref':
                exit(Format(Fr.Number()) + '/' + Format(Fr.Value()));
            'temprec':
                exit(Format(Tmp.Count()) + '/' + Format(Tmp."No.") + '/' + Tmp.Txt + '/' + Tmp.GetFilter("No."));
            'blob':
                begin
                    TmpB.B.CreateInStream(BIns);
                    BIns.ReadText(K);
                end;
            'cuvar':
                exit(Format(Help.Count()));
            'cuvarSingle':
                exit(Format(Single.Count()));
            'faceSingle':
                exit(Format(FaceS.Count()));
            'faceNormal':
                exit(Format(FaceN.Count()));
            'variantText':
                K := VarT;
            'variantRec':
                begin
                    VRow.Copy(VarR, false);
                    exit(Format(VRow."No.") + '/' + VRow.Txt);
                end;
            'secretEmpty':
                exit(Format(Secret.IsEmpty()));
            'decimal':
                exit(Format(Dec, 0, 9));
            'biginteger':
                exit(Format(Big));
            'code':
                exit(Cod);
            'text20':
                exit(Txt20);
            'date':
                exit(Format(Dat, 0, 9));
            'time':
                exit(Format(Tim, 0, 9));
            'datetime':
                exit(Format(Dtm, 0, 9));
            'duration':
                exit(Format(Dur, 0, 9));
            'guid':
                exit(Format(Gd));
            'option':
                exit(Format(Opt));
            'enum':
                exit(Format(En));
        end;
        exit(K);
    end;
}

// Neighbors the list does not name: each keeps the refusal.
codeunit 50120 "TY Other Element"
{
    SingleInstance = true;

    var
        V: XmlElement;
        N: Integer;

    procedure Fill()
    begin
        V := XmlElement.Create('e');
        N := 1;
    end;

    procedure Get(): Integer
    begin
        exit(N);
    end;
}

codeunit 50121 "TY Other ListDecimal"
{
    SingleInstance = true;

    var
        V: List of [Decimal];
        N: Integer;

    procedure Fill()
    begin
        V.Add(1.5);
        N := 1;
    end;

    procedure Get(): Integer
    begin
        exit(N);
    end;
}

codeunit 50122 "TY Other VariantInteger"
{
    SingleInstance = true;

    var
        V: Variant;
        N: Integer;

    procedure Fill()
    begin
        V := 5;
        N := 1;
    end;

    procedure Get(): Integer
    begin
        exit(N);
    end;
}

codeunit 50123 "TY Other VariantUnassigned"
{
    SingleInstance = true;

    var
        V: Variant;
        N: Integer;

    procedure Fill()
    begin
        N := 1;
    end;

    procedure Get(): Integer
    begin
        exit(N);
    end;
}

codeunit 50124 "TY Other DictTextInt"
{
    SingleInstance = true;

    var
        V: Dictionary of [Text, Integer];
        N: Integer;

    procedure Fill()
    begin
        V.Add('a', 1);
        N := 1;
    end;

    procedure Get(): Integer
    begin
        exit(N);
    end;
}

codeunit 50125 "TY Deep Help"
{
    var
        V: List of [Decimal];
}

codeunit 50126 "TY Other HelperHolds"
{
    SingleInstance = true;

    var
        V: Codeunit "TY Deep Help";
        N: Integer;

    procedure Fill()
    begin
        N := 1;
    end;

    procedure Get(): Integer
    begin
        exit(N);
    end;
}

codeunit 50127 "TY Other FaceUnassigned"
{
    SingleInstance = true;

    var
        V: Interface "TY Face";
        N: Integer;

    procedure Fill()
    begin
        N := 1;
    end;

    procedure Get(): Integer
    begin
        exit(N);
    end;
}

// A listed type (Decimal) in a codeunit that a setup-ask subscriber writes too: its fill order against the login's
// reads is not measured, so it keeps main's answer.
codeunit 50128 "TY Other AskFed"
{
    SingleInstance = true;

    var
        D: Decimal;
        N: Integer;

    procedure Fill()
    begin
        D := 1.5;
        N := 1;
    end;

    procedure Get(): Integer
    begin
        exit(N);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure OnAsk(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = 0 then
            D := 2.5;
    end;
}

codeunit 50107 "TY Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure OnLogin()
    var
        Hold: Codeunit "TY Hold";
        Element: Codeunit "TY Other Element";
        ListDecimal: Codeunit "TY Other ListDecimal";
        VariantInteger: Codeunit "TY Other VariantInteger";
        VariantUnassigned: Codeunit "TY Other VariantUnassigned";
        DictTextInt: Codeunit "TY Other DictTextInt";
        HelperHolds: Codeunit "TY Other HelperHolds";
        FaceUnassigned: Codeunit "TY Other FaceUnassigned";
        AskFed: Codeunit "TY Other AskFed";
    begin
        AskFed.Fill();
        if not Hold.IsFilled() then
            Hold.Fill();
        Element.Fill();
        ListDecimal.Fill();
        VariantInteger.Fill();
        VariantUnassigned.Fill();
        DictTextInt.Fill();
        HelperHolds.Fill();
        FaceUnassigned.Fill();
    end;
}

// The reporter's shape: a setup-ask subscriber reads the holder, so the test runner's own row writes read it.
codeunit 50108 "TY Asks"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure OnAsk(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Hold: Codeunit "TY Hold";
    begin
        if Hold.IsFilled() then;
    end;
}
