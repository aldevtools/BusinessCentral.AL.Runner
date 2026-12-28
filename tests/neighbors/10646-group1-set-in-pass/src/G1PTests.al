// Rows 1 to 5, Flag on the even ones, Tag = 1 on the even ones. A set stands or not when an export begins, and the trigger of a
// row acts on it. Where main runs the export, the test expects what main writes; elsewhere it expects the rows of the set.
table 97960 "G1P Row"
{
    fields { field(1; Id; Integer) { } field(2; Flag; Boolean) { } field(3; Tag; Integer) { } field(4; Tm; Time) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 97961 "G1P Other" { fields { field(1; Id; Integer) { } field(2; Tag; Integer) { } } keys { key(PK; Id) { } } }
table 97962 "G1P Blob" { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { } } }

codeunit 97960 "G1P State"
{
    SingleInstance = true;
    var
        Holder, Copied : Record "G1P Row";
        Steps: Dictionary of [Integer, Text];
        Seen, OnModify : Text;
        Calls: Integer;

    procedure At(Call: Integer; List: Text) begin Steps.Set(Call, List); end;
    procedure WhenModified(List: Text) begin OnModify := List; end;
    procedure Again() begin Calls := 0; Seen := ''; Clear(Steps); end;
    procedure Saw(Expected: Text) begin if Seen <> Expected then Error('saw "%1"', Seen); end;

    procedure Row(var Rows: Record "G1P Row")
    var List: Text;
    begin
        Calls += 1;
        Seen += Format(Rows.Id);
        if Steps.Get(Calls, List) then Acts(List, Rows);
    end;

    procedure Modified()
    var Rows: Record "G1P Row"; List: Text;
    begin
        List := OnModify;
        OnModify := '';
        if List <> '' then Acts(List, Rows);
    end;

    procedure Acts(List: Text; var Rows: Record "G1P Row")
    var Part: Text;
    begin
        foreach Part in List.Split(',') do Act(Part, Rows);
    end;

    local procedure Act(Part: Text; var Rows: Record "G1P Row")
    var R: Record "G1P Row"; O: Record "G1P Other"; Inner: XmlPort "G1P Inner"; Blob: Record "G1P Blob" temporary; Os: OutStream;
    begin
            R.FilterGroup(1); Holder.FilterGroup(1); O.FilterGroup(1); Copied.FilterGroup(1);
            case Part of
                'other-flag': R.SetRange(Flag, true);
                'other-noflag': R.SetRange(Flag, false);
                'other-unflag': R.SetRange(Flag);
                'other-untag': R.SetRange(Tag);
                'hold-flag': Holder.SetRange(Flag, true);
                'hold-noflag': Holder.SetRange(Flag, false);
                'hold-tag': Holder.SetRange(Tag, 1);
                'hold-time': begin Holder.SetRange(Flag); Holder.SetRange(Tm, 0T); end;
                'hold-none': Holder.SetRange(Flag);
                'copy': Copied.Copy(Holder);
                'copy-tag': Copied.SetRange(Tag, 0);
                'other-table': O.SetRange(Tag, 1);
                'modify': begin Rows.Tm := 010000T; Rows.Modify(); end;
                'inner': begin Blob.Data.CreateOutStream(Os); Inner.SetDestination(Os); Inner.Export(); end;
            end;
            R.FilterGroup(0); Holder.FilterGroup(0); O.FilterGroup(0); Copied.FilterGroup(0);
    end;
}

codeunit 97961 "G1P Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"G1P Row", 'OnAfterModifyEvent', '', false, false)]
    local procedure Modified()
    var S: Codeunit "G1P State";
    begin
        S.Modified();
    end;
}

xmlport 97960 "G1P Xml"
{
    Direction = Export; UseRequestPage = false;
    schema { textelement(Root) { tableelement(Rows; "G1P Row") { fieldelement(Id; Rows.Id) { }
        trigger OnAfterGetRecord() var S: Codeunit "G1P State"; begin S.Row(Rows); end; } } }
}

xmlport 97961 "G1P Text"
{
    Direction = Export; UseRequestPage = false; Format = VariableText;
    schema { textelement(Root) { tableelement(Rows; "G1P Row") { fieldelement(Id; Rows.Id) { }
        trigger OnAfterGetRecord() var S: Codeunit "G1P State"; begin S.Row(Rows); end; } } }
}

xmlport 97962 "G1P Fixed"
{
    Direction = Export; UseRequestPage = false; Format = FixedText;
    schema { textelement(Root) { tableelement(Rows; "G1P Row") { fieldelement(Id; Rows.Id) { Width = 5; }
        trigger OnAfterGetRecord() var S: Codeunit "G1P State"; begin S.Row(Rows); end; } } }
}

xmlport 97963 "G1P Once"
{
    Direction = Export; UseRequestPage = false;
    schema { textelement(Root) { tableelement(Rows; "G1P Row") { MaxOccurs = Once; fieldelement(Id; Rows.Id) { }
        trigger OnAfterGetRecord() var S: Codeunit "G1P State"; begin S.Row(Rows); end; } } }
}

xmlport 97964 "G1P Pre Item"
{
    Direction = Export; UseRequestPage = false;
    schema { textelement(Root) { tableelement(Rows; "G1P Row") { fieldelement(Id; Rows.Id) { }
        trigger OnPreXmlItem() var S: Codeunit "G1P State"; begin S.Acts('hold-flag', Rows); end;
        trigger OnAfterGetRecord() var S: Codeunit "G1P State"; begin S.Row(Rows); end; } } }
}

xmlport 97965 "G1P Inner"
{
    Direction = Export; UseRequestPage = false;
    schema { textelement(Root) { tableelement(Rows; "G1P Row") { fieldelement(Id; Rows.Id) { }
        trigger OnAfterGetRecord() var S: Codeunit "G1P State"; begin S.Acts('hold-noflag', Rows); end; } } }
}

codeunit 97965 "G1P Tests"
{
    Subtype = Test;
    var S: Codeunit "G1P State"; Blob: Record "G1P Blob" temporary; None: Record "G1P Row";

    local procedure Start(Before: Text; First: Text; Second: Text)
    var R: Record "G1P Row"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Tag := (I + 1) mod 2; R.Insert();
        end;
        Commit();
        S.At(1, First); S.At(2, Second);
        S.Acts(Before, None);
    end;

    local procedure RunXml(Port: Integer)
    var Os: OutStream;
    begin
        Blob.Data.CreateOutStream(Os);
        Xmlport.Export(Port, Os);
    end;

    // The set stays: served.
    [Test] procedure Xml_SetStays() begin Start('hold-flag', '', ''); RunXml(97960); S.Saw('24'); end;
    [Test] procedure Text_SetStays() begin Start('hold-flag', '', ''); RunXml(97961); S.Saw('24'); end;
    [Test] procedure Fixed_SetStays() begin Start('hold-flag', '', ''); RunXml(97962); S.Saw('24'); end;
    [Test] procedure Xml_SetStays_Modify() begin Start('hold-flag', 'modify', ''); RunXml(97960); S.Saw('24'); end;
    [Test] procedure Xml_HolderSetsTheSame() begin Start('hold-flag', 'hold-flag', ''); RunXml(97960); S.Saw('24'); end;
    [Test] procedure Xml_SetOfOtherTable() begin Start('hold-flag', 'other-table', ''); RunXml(97960); S.Saw('24'); end;

    // A variable that does not hold the set changes it: main refuses the change.
    [Test] procedure Xml_OtherReplaces() begin Start('hold-flag', 'other-noflag', ''); RunXml(97960); S.Saw('235'); end;
    [Test] procedure Xml_OtherReplaces_Modify() begin Start('hold-flag', 'other-noflag,modify', ''); RunXml(97960); S.Saw('235'); end;
    [Test] procedure Xml_ModifyRow1_OtherReplacesRow2() begin Start('hold-flag', 'modify', 'other-noflag'); RunXml(97960); S.Saw('245'); end;
    [Test] procedure Xml_OtherReplacesAndBack() begin Start('hold-flag', 'other-noflag,other-flag', ''); RunXml(97960); S.Saw('24'); end;
    [Test] procedure Text_OtherReplaces() begin Start('hold-flag', 'other-noflag', ''); RunXml(97961); S.Saw('235'); end;
    [Test] procedure Fixed_OtherReplaces() begin Start('hold-flag', 'other-noflag', ''); RunXml(97962); S.Saw('235'); end;
    [Test] procedure Once_OtherTakesBack() begin Start('hold-flag', 'other-unflag', ''); RunXml(97963); S.Saw('2'); end;
    [Test] procedure Xml_SubscriberReplaces() begin S.WhenModified('other-noflag'); Start('hold-flag', 'modify', ''); RunXml(97960); S.Saw('235'); end;

    // A change that main runs, over rows main reads without the set.
    [Test] procedure Xml_HolderReplaces() begin Start('hold-flag', 'hold-noflag', ''); RunXml(97960); S.Saw('235'); end;
    [Test] procedure Text_HolderReplaces() begin Start('hold-flag', 'hold-noflag', ''); RunXml(97961); S.Saw('235'); end;
    [Test] procedure Xml_HolderReplacesAndBack() begin Start('hold-flag', 'hold-noflag,hold-flag', ''); RunXml(97960); S.Saw('24'); end;
    [Test] procedure Xml_OtherTakesTagBack() begin Start('hold-tag', 'other-untag', ''); RunXml(97960); S.Saw('2345'); end;
    [Test] procedure Xml_InnerExportReplaces() begin Start('hold-flag', 'inner', ''); RunXml(97960); S.Saw('235'); end;

    // No set stands when the pass begins: main runs the change, and its rows stay.
    [Test] procedure Xml_FirstSetInPass() begin Start('', 'hold-flag', ''); RunXml(97960); S.Saw('12345'); end;
    [Test] procedure Text_FirstSetInPass() begin Start('', 'hold-flag', ''); RunXml(97961); S.Saw('12345'); end;
    [Test] procedure Xml_FirstSetInPreXmlItem() begin Start('', '', ''); RunXml(97964); S.Saw('12345'); end;
    [Test] procedure Xml_FirstSetByOther_ThenAnother() begin Start('', 'other-flag', 'other-noflag'); RunXml(97960); S.Saw('12345'); end;
    [Test] procedure Xml_FirstSetInPass_AfterOthersTakeBack() begin Start('hold-flag,other-unflag', 'other-flag', ''); RunXml(97960); S.Saw('124'); end;
    [Test] procedure Xml_StaleCopySets_AfterHolderTookBack() begin Start('hold-flag,copy,hold-none', 'copy-tag', ''); RunXml(97960); S.Saw('12345'); end;
    [Test] procedure Xml_StaleCopySets_AfterOtherTookBack() begin Start('hold-tag,copy,other-untag', 'copy-tag', ''); RunXml(97960); S.Saw('135'); end;

    // The second pass over a set in a form that no cell has: main's rows.
    [Test]
    procedure Text_AgainOverUnmeasuredSet()
    var V: XmlPort "G1P Text"; Os: OutStream;
    begin
        Start('hold-flag', '', '');
        Blob.Data.CreateOutStream(Os); V.SetDestination(Os); V.Export();
        S.Again(); S.Acts('hold-time', None);
        V.Export(); S.Saw('12345');
    end;

    [Test]
    procedure Xml_AgainOverUnmeasuredSet()
    var V: XmlPort "G1P Xml"; Os: OutStream;
    begin
        Start('hold-flag', '', '');
        Blob.Data.CreateOutStream(Os); V.SetDestination(Os); V.Export();
        S.Again(); S.Acts('hold-time', None);
        V.Export(); S.Saw('12345');
    end;
}
