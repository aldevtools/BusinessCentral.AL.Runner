//! `ClearAll()` resets a codeunit instance another variable shares in place (`clear_shared_codeunit/shared_instance.rs`,
//! assumption clear-all-shared-instance, al-runner issue 12493). The cells of the probe app are the corpus's; these tests
//! hold one served shape per owner kind and the refusals of the gate.

use crate::clear_shared_codeunit::{assert_refused, run_marked};
use al_builtins::assumptions::Assumption;

const SOURCE: &str = "
interface SiFace { procedure Name(): Text; }
table 50970 SiRow { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
codeunit 50971 SiHandler implements SiFace { var V: Text; Tmp: Record SiRow temporary;
    procedure SetV(N: Text) begin V := N; Tmp.No += 1; Tmp.Insert(); end;
    procedure Share(var R: Record SiRow temporary) begin R.Copy(Tmp, true); end;
    procedure Name(): Text begin exit('h' + V + Format(Tmp.Count())); end; }
codeunit 50972 SiByte implements SiFace { var B: Byte;
    procedure Name(): Text begin exit('b' + Format(B)); end; }
codeunit 50973 SiPlain { var Def: Codeunit SiHandler; Cur: Interface SiFace; N: Integer;
    procedure Init() begin Use(Def); end;
    procedure Use(H: Interface SiFace) begin N += 1; ClearAll(); Cur := H; end;
    procedure Wipe() begin ClearAll(); end;
    procedure Name(): Text begin exit(Cur.Name() + Format(N)); end; }
page 50974 SiPage { var Def: Codeunit SiHandler; Cur: Interface SiFace;
    procedure Init() begin Use(Def); end;
    procedure Use(H: Interface SiFace) begin ClearAll(); Cur := H; end;
    procedure Name(): Text begin exit(Cur.Name()); end; }
table 50975 SiTable { fields { field(1; No; Integer) { } } var Def: Codeunit SiHandler; Cur: Interface SiFace;
    procedure Init() begin Use(Def); end;
    procedure Use(H: Interface SiFace) begin ClearAll(); Cur := H; end;
    procedure Name(): Text begin exit(Cur.Name()); end; }
page 50976 SiExtended { var Def: Codeunit SiHandler; Cur: Interface SiFace;
    procedure Init() begin Use(Def); end;
    procedure Use(H: Interface SiFace) begin ClearAll(); Cur := H; end; }
pageextension 50977 SiExt extends SiExtended { var Other: Codeunit SiHandler; }
codeunit 50920 T {
    procedure NeverCalled(): Text var H: Codeunit SiPlain; begin H.Init(); exit(H.Name()); end;
    procedure OnPage(): Text var H: Page SiPage; begin H.Init(); exit(H.Name()); end;
    procedure OnTable(): Text var H: Record SiTable; begin H.Init(); exit(H.Name()); end;
    procedure CallerShares(): Text var H: Codeunit SiPlain; V: Codeunit SiHandler;
    begin V.SetV('x'); H.Use(V); H.Wipe(); exit(V.Name() + '/' + H.Name()); end;
    procedure OtherGlobalKind(): Text var H: Codeunit SiPlain; V: Codeunit SiByte;
    begin H.Use(V); H.Wipe(); exit(H.Name()); end;
    procedure TableShared(): Text var H: Codeunit SiPlain; V: Codeunit SiHandler; R: Record SiRow temporary;
    begin V.SetV('x'); V.Share(R); H.Use(V); H.Wipe(); exit(V.Name()); end;
    procedure ExtensionGlobal(): Text var H: Page SiExtended; begin H.Init(); exit('ran'); end;
}";

fn cell(name: &str) -> (String, bool) {
    run_marked(SOURCE, name, vec![], Assumption::ClearAllSharedInstance)
}

/// C01, C03 and C05: a never called global handed to the owner's own procedure as an interface.
#[test]
fn a_never_called_global_stays_usable_in_every_owner() {
    assert_eq!(cell("NeverCalled"), ("h00".into(), true));
    assert_eq!(cell("OnPage"), ("h0".into(), true));
    assert_eq!(cell("OnTable"), ("h0".into(), true));
}

/// C13: the caller's variable reads the reset, the row stays, and the interface global is still assigned.
#[test]
fn an_interface_global_shared_with_the_caller_is_reset_and_stays_assigned() {
    assert_eq!(cell("CallerShares"), ("h1/h10".into(), true));
}

#[test]
fn a_shape_the_rule_is_not_measured_for_refuses() {
    for name in ["OtherGlobalKind", "TableShared", "ExtensionGlobal"] {
        assert_refused(
            name,
            &cell(name).0,
            "another variable shares, in a shape the corpus does not pin",
        );
    }
}
