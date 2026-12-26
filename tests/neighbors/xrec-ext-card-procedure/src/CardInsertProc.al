// Rec.ExtProc() and a codeunit that calls an extension procedure while a card inserts its record.

codeunit 50600 "XPC Mode" { SingleInstance = true; var Mode: Text; Log: Text; procedure Set(M: Text) begin Mode := M; Log := ''; end; procedure Get(): Text begin exit(Mode); end; procedure Add(V: Text) begin Log += V + ';'; end; procedure Dump(): Text begin exit(Log); end; }
interface "XPC IReader" { procedure Read(var Loc: Record Location); }
codeunit 50601 "XPC Reader" implements "XPC IReader"
{
    procedure Read(var Loc: Record Location) var Mode: Codeunit "XPC Mode"; begin Mode.Add('p ' + Loc.ExtProc()); end;
    procedure Two(var Loc: Record Location) begin Read(Loc); end;
    procedure Three(var Loc: Record Location) begin Two(Loc); end;
    procedure View(var Loc: Record Location) var Mode: Codeunit "XPC Mode"; begin Mode.Add('v ' + Loc.ExtView()); end;
    procedure Write(var Loc: Record Location) var Mode: Codeunit "XPC Mode"; begin Loc.ExtWrite(); Mode.Add('w ' + Loc.ExtProc()); end;
}
tableextension 50602 "XPC Location Ext" extends Location
{
    fields { field(50600; "XPC Check"; Integer) { trigger OnValidate() var Mode: Codeunit "XPC Mode"; Reader: Codeunit "XPC Reader"; begin case Mode.Get() of 'inside': Reader.Read(Rec); 'insideview': Reader.View(Rec); 'insidewrite': Reader.Write(Rec); 'nested': Rec.Validate("XPC Other", 1); 'insidedirect': Mode.Add('p ' + Rec.ExtProc()); end; end; } field(50601; "XPC Other"; Integer) { trigger OnValidate() var Reader: Codeunit "XPC Reader"; begin Reader.Read(Rec); end; } }
    procedure ExtProc(): Text begin exit(xRec.Name); end;
    procedure ExtView(): Text begin exit('<' + xRec.GetFilters() + '> ' + xRec.GetPosition(false) + ' ' + xRec.CurrentKey()); end;
    procedure ExtWrite() begin xRec.Name := 'W'; end;
    trigger OnBeforeInsert() var Mode: Codeunit "XPC Mode"; Reader: Codeunit "XPC Reader"; begin if Mode.Get() = 'before' then Reader.Read(Rec); end;
    trigger OnInsert() var Mode: Codeunit "XPC Mode"; Reader: Codeunit "XPC Reader"; begin if Mode.Get() = 'insert' then Reader.Read(Rec); end;
    trigger OnAfterInsert()
    var Mode: Codeunit "XPC Mode"; Reader: Codeunit "XPC Reader"; IReader: Interface "XPC IReader";
    begin
        Mode.Add('x ' + xRec.Name);
        case Mode.Get() of
            'one': Reader.Read(Rec);
            'two': Reader.Two(Rec);
            'three': Reader.Three(Rec);
            'interface': begin IReader := Reader; IReader.Read(Rec); end;
            'validate': begin Rec.Validate("XPC Check", 1); Reader.Read(Rec); end;
            'inside', 'insideview', 'insidewrite': Rec.Validate("XPC Check", 1);
            'view': Reader.View(Rec);
            'filteredview': begin Rec.SetRange(Name, 'DEF'); Reader.View(Rec); end;
            'write': Reader.Write(Rec);
            'nested', 'insidedirect', 'subbefore', 'subafter', 'subbefore2', 'subafter2': Rec.Validate("XPC Check", 1);
            'direct': Mode.Add('p ' + Rec.ExtProc());
        end;
    end;
}
codeunit 50605 "XPC Subscribers"
{
    [EventSubscriber(ObjectType::Table, Database::Location, 'OnBeforeValidateEvent', 'XPC Check', false, false)]
    local procedure BeforeCheck(var Rec: Record Location)
    var Mode: Codeunit "XPC Mode"; Reader: Codeunit "XPC Reader";
    begin
        case Mode.Get() of
            'subbefore': Reader.Read(Rec);
            'subbefore2': Reader.Two(Rec);
        end;
    end;
    [EventSubscriber(ObjectType::Table, Database::Location, 'OnAfterValidateEvent', 'XPC Check', false, false)]
    local procedure AfterCheck(var Rec: Record Location)
    var Mode: Codeunit "XPC Mode"; Reader: Codeunit "XPC Reader";
    begin
        case Mode.Get() of
            'subafter': Reader.Read(Rec);
            'subafter2': Reader.Two(Rec);
        end;
    end;
}
page 50603 "XPC Card"
{
    PageType = Card; SourceTable = Location; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Code; Rec.Code) { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Rec.Name := 'DEF'; end;
}
codeunit 50604 "XPC Tests"
{
    Subtype = Test; TestPermissions = Disabled;
    local procedure Insert(M: Text) begin Insert(M, 'x DEF;p DEF;'); end;
    local procedure Insert(M: Text; Want: Text)
    var Loc: Record Location; Card: TestPage "XPC Card"; Mode: Codeunit "XPC Mode";
    begin
        Loc.DeleteAll(); Mode.Set(M);
        Card.OpenNew(); Card.Code.SetValue('XPC1'); Card.Close();
        if Mode.Dump() <> Want then Error('GOT %1', Mode.Dump());
    end;
    [Test] procedure OneCodeunit() begin Insert('one'); end;
    [Test] procedure TwoProcedures() begin Insert('two'); end;
    [Test] procedure ThreeProcedures() begin Insert('three'); end;
    [Test] procedure ThroughInterface() begin Insert('interface'); end;
    [Test] procedure AfterAValidate() begin Insert('validate'); end;
    [Test] procedure InsideAValidate() begin Insert('inside'); end;
    [Test] procedure DirectInsideAValidate() begin Insert('insidedirect'); end;
    [Test] procedure InsideANestedValidate() begin Insert('nested'); end;
    [Test] procedure SubscriberBeforeValidate() begin Insert('subbefore'); end;
    [Test] procedure SubscriberAfterValidate() begin Insert('subafter'); end;
    [Test] procedure SubscriberBeforeValidateTwo() begin Insert('subbefore2'); end;
    [Test] procedure SubscriberAfterValidateTwo() begin Insert('subafter2'); end;
    [Test] procedure View() begin Insert('view', 'x DEF;v <> Field1=0() Code;'); end;
    [Test] procedure ViewInsideAValidate() begin Insert('insideview', 'x DEF;v <> Field1=0() Code;'); end;
    [Test] procedure ViewOfAFilteredRec() begin Insert('filteredview', 'x DEF;v <Name: DEF> Field1=0() Code;'); end;
    [Test] procedure RefusedDirect() begin Insert('direct'); end;
    [Test] procedure RefusedWrite() begin Insert('write'); end;
    [Test] procedure RefusedWriteInsideAValidate() begin Insert('insidewrite'); end;
    [Test] procedure RefusedOnBeforeInsert() begin Insert('before'); end;
    [Test] procedure RefusedOnInsert() begin Insert('insert'); end;
}
