import { describe, expect, it } from "vitest";
import { cvToJSON, uintCV, boolCV } from "@stacks/transactions";

const accounts = simnet.getAccounts();
const address1 = accounts.get("wallet_1")!;

describe("Property Performance Analytics - Minimal", () => {
  it("should register a new property successfully", () => {
    const { result } = simnet.callPublicFn(
      "property-analytics",
      "register-property", 
      [uintCV(1), uintCV(1000000000000), uintCV(365)],
      address1
    );
    
    expect(result).toBeOk(boolCV(true));
  });
});
