// Review round 4 of PR 9525: the other variable's Modify of the cells :790 and :810 changes the field Note only
// (record/validate/XRecTableProcThroughCodeunit.al:798-799, :818-819). Each test is a codeunit of its own.

// the cell :790: Commit, then another variable changes Note only.
codeunit 50410 "XR4 T50410"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CommittedRow_OtherModifiesNote()
    var
        Lib: Codeunit "XR4 Lib";
        Item: Record "XR4 Item";
        Other: Record "XR4 Item";
        Read: Record "XR4 Item";
    begin
        Lib.AfterInsert(Item);
        Commit();
        Other.Get('T1');
        Other.Note := 'm';
        Other.Modify(false);
        Read.Get('T1');
        Read.Validate(Value, 15);
        Lib.Expect(Read.Seen, 10);
    end;
}

// the cell :810: no Commit, another variable changes Note only.
codeunit 50411 "XR4 T50411"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure InsertedRow_OtherModifiesNote()
    var
        Lib: Codeunit "XR4 Lib";
        Item: Record "XR4 Item";
        Other: Record "XR4 Item";
        Read: Record "XR4 Item";
    begin
        Lib.AfterInsert(Item);
        Other.Get('T1');
        Other.Note := 'm';
        Other.Modify(false);
        Read.Get('T1');
        Read.Validate(Value, 15);
        Lib.Expect(Read.Seen, 10);
    end;
}

// as :790, the Modify changes Value instead of Note.
codeunit 50412 "XR4 T50412"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CommittedRow_OtherModifiesValue()
    var
        Lib: Codeunit "XR4 Lib";
        Item: Record "XR4 Item";
        Other: Record "XR4 Item";
        Read: Record "XR4 Item";
    begin
        Lib.AfterInsert(Item);
        Commit();
        Other.Get('T1');
        Other.Value := 99;
        Other.Modify(false);
        Read.Get('T1');
        Read.Validate(Value, 15);
        Lib.Expect(Read.Seen, 10);
    end;
}

// as :790, the Modify changes Extra instead of Note.
codeunit 50413 "XR4 T50413"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CommittedRow_OtherModifiesExtra()
    var
        Lib: Codeunit "XR4 Lib";
        Item: Record "XR4 Item";
        Other: Record "XR4 Item";
        Read: Record "XR4 Item";
    begin
        Lib.AfterInsert(Item);
        Commit();
        Other.Get('T1');
        Other.Extra := 1;
        Other.Modify(false);
        Read.Get('T1');
        Read.Validate(Value, 15);
        Lib.Expect(Read.Seen, 10);
    end;
}

// as :790, the Modify changes Note and Extra.
codeunit 50414 "XR4 T50414"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CommittedRow_OtherModifiesNoteAndExtra()
    var
        Lib: Codeunit "XR4 Lib";
        Item: Record "XR4 Item";
        Other: Record "XR4 Item";
        Read: Record "XR4 Item";
    begin
        Lib.AfterInsert(Item);
        Commit();
        Other.Get('T1');
        Other.Note := 'm';
        Other.Extra := 1;
        Other.Modify(false);
        Read.Get('T1');
        Read.Validate(Value, 15);
        Lib.Expect(Read.Seen, 10);
    end;
}

// as :790, the Modify changes no field.
codeunit 50415 "XR4 T50415"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CommittedRow_OtherModifiesNothing()
    var
        Lib: Codeunit "XR4 Lib";
        Item: Record "XR4 Item";
        Other: Record "XR4 Item";
        Read: Record "XR4 Item";
    begin
        Lib.AfterInsert(Item);
        Commit();
        Other.Get('T1');
        Other.Modify(false);
        Read.Get('T1');
        Read.Validate(Value, 15);
        Lib.Expect(Read.Seen, 10);
    end;
}

// as :810, the Modify changes Value instead of Note.
codeunit 50416 "XR4 T50416"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure InsertedRow_OtherModifiesValue()
    var
        Lib: Codeunit "XR4 Lib";
        Item: Record "XR4 Item";
        Other: Record "XR4 Item";
        Read: Record "XR4 Item";
    begin
        Lib.AfterInsert(Item);
        Other.Get('T1');
        Other.Value := 99;
        Other.Modify(false);
        Read.Get('T1');
        Read.Validate(Value, 15);
        Lib.Expect(Read.Seen, 10);
    end;
}

// as :810, the Modify changes Note and Value.
codeunit 50417 "XR4 T50417"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure InsertedRow_OtherModifiesNoteAndValue()
    var
        Lib: Codeunit "XR4 Lib";
        Item: Record "XR4 Item";
        Other: Record "XR4 Item";
        Read: Record "XR4 Item";
    begin
        Lib.AfterInsert(Item);
        Other.Get('T1');
        Other.Note := 'm';
        Other.Value := 99;
        Other.Modify(false);
        Read.Get('T1');
        Read.Validate(Value, 15);
        Lib.Expect(Read.Seen, 10);
    end;
}
