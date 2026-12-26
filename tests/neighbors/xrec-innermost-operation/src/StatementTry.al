// A [TryFunction] called as a plain statement, around each call whose statement facts the frames decide
// (`insert_delete_xrec.rs` `Session::frames_miss`): main answers, and so does the head.
codeunit 50170 "XN St Log"
{
    SingleInstance = true;
    var Log: Text;
    procedure Start() begin Log := ''; end;
    procedure Note(V: Text) begin Log += V + ';'; end;
    procedure Take(): Text begin exit(Log); end;
}
table 50171 "XN St Row"
{
    fields { field(1; Id; Integer) { } field(2; Serial; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
    procedure Proc(At: Text) var Log: Codeunit "XN St Log"; begin Log.Note(At + Format(xRec.Serial)); end;
    trigger OnModify() begin Proc('m'); end;
    trigger OnRename() begin Proc('r'); end;
    trigger OnDelete() begin Proc('d'); end;
}
codeunit 50172 "XN St Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"XN St Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure Inserted(var Rec: Record "XN St Row"; RunTrigger: Boolean)
    begin
        if not RunTrigger and not Rec.IsTemporary() then Rec.Proc('i');
    end;
    [EventSubscriber(ObjectType::Table, Database::"XN St Row", 'OnAfterDeleteEvent', '', false, false)]
    local procedure Deleted(var Rec: Record "XN St Row"; RunTrigger: Boolean)
    begin
        if not RunTrigger and not Rec.IsTemporary() then Rec.Proc('x');
    end;
}
codeunit 50173 "XN St Do"
{
    [TryFunction] procedure Modify(var R: Record "XN St Row") begin R.Modify(true); end;
    [TryFunction] procedure Rename(var R: Record "XN St Row") begin R.Rename(2); end;
    [TryFunction] procedure Insert(var R: Record "XN St Row") begin R.Insert(false); end;
    [TryFunction] procedure Delete(var R: Record "XN St Row") begin R.Delete(false); end;
    [TryFunction] procedure DeleteAll(var R: Record "XN St Row") begin R.DeleteAll(true); end;
    procedure Outer(var R: Record "XN St Row") begin Modify(R); end;
    [TryFunction] procedure Used(var R: Record "XN St Row") begin Modify(R); end;
}
codeunit 50174 "XN St Tests"
{
    Subtype = Test;
    [Test] procedure StatementTry_Modify() var R: Record "XN St Row"; D: Codeunit "XN St Do"; L: Codeunit "XN St Log"; begin Start(R, true); L.Start(); R.Serial := 43; D.Modify(R); Check('m42;'); end;
    [Test] procedure StatementTry_Rename() var R: Record "XN St Row"; D: Codeunit "XN St Do"; L: Codeunit "XN St Log"; begin Start(R, true); L.Start(); D.Rename(R); Check('r42;'); end;
    [Test] procedure StatementTry_Insert() var R: Record "XN St Row"; D: Codeunit "XN St Do"; L: Codeunit "XN St Log"; begin Start(R, false); L.Start(); D.Insert(R); Check('i42;'); end;
    [Test] procedure StatementTry_Delete() var R: Record "XN St Row"; D: Codeunit "XN St Do"; L: Codeunit "XN St Log"; begin Start(R, true); L.Start(); D.Delete(R); Check('x42;'); end;
    [Test] procedure StatementTry_DeleteAll() var R: Record "XN St Row"; D: Codeunit "XN St Do"; L: Codeunit "XN St Log"; begin Start(R, true); L.Start(); D.DeleteAll(R); Check('d42;'); end;
    [Test] procedure StatementTryInAProcedure_Modify() var R: Record "XN St Row"; D: Codeunit "XN St Do"; L: Codeunit "XN St Log"; begin Start(R, true); L.Start(); R.Serial := 43; D.Outer(R); Check('m42;'); end;
    [Test] procedure StatementTryInAUsedTry_Modify() var R: Record "XN St Row"; D: Codeunit "XN St Do"; L: Codeunit "XN St Log"; begin Start(R, true); L.Start(); R.Serial := 43; if not D.Used(R) then Error('GOT %1', GetLastErrorText()); Check('m42;'); end;
    local procedure Start(var R: Record "XN St Row"; Insert: Boolean)
    begin
        R.DeleteAll();
        R.Id := 1; R.Serial := 42;
        if Insert then begin R.Insert(); R.Get(1); end;
    end;
    local procedure Check(Want: Text)
    var L: Codeunit "XN St Log"; Got: Text;
    begin
        Got := L.Take();
        if Got <> Want then Error('GOT %1', Got);
    end;
}
