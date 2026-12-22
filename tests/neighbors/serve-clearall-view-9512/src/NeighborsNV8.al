// Neighbor of ClearSharedCodeunitSaleTreeIfaceView.al (corpus PR 1810): the view is the root of its own one-node tree,
// held by a global of the test codeunit and by a SingleInstance holder with one view global and an Integer. No cell
// measures a view outside the sale tree; the runner refuses it.

codeunit 91280 "NV8 View" implements "CSX Serializable"
{
    var
        Content: JsonObject;
        Id: Guid;
        Cache: Boolean;

    procedure Dirty()
    begin
        if not Content.Contains('k') then
            Content.Add('k', 1);
        Id := CreateGuid();
        Cache := true;
    end;

    procedure Serialize(): Text
    begin
        exit(StrSubstNo('View[%1|%2|%3]', Content.Keys().Count(), IsNullGuid(Id), Cache));
    end;
}

codeunit 91281 "NV8 Holder"
{
    SingleInstance = true;

    var
        H: Codeunit "NV8 View";
        N: Integer;

    procedure Hold(V: Codeunit "NV8 View")
    begin
        H := V;
        N += 1;
    end;

    procedure State(): Text
    begin
        exit(H.Serialize());
    end;
}

codeunit 91282 "NV8 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        V: Codeunit "NV8 View";

    [Test]
    procedure ViewRoot_SessionHolder_ClearAll()
    var
        Holder: Codeunit "NV8 Holder";
    begin
        V.Dirty();
        Holder.Hold(V);
        ClearAll();
        if Holder.State() <> V.Serialize() then
            Error('The holder and the test global differ: %1 %2', Holder.State(), V.Serialize());
    end;
}
