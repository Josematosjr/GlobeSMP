#!/bin/bash
# Sets up Microsoft Artifact Signing for Globe's Windows files. Runs in the Azure Cloud Shell, as often as you like:
# it only adds what is missing. The first run makes the account ($9.99 a month from then on). When Microsoft has
# checked your identity and the certificate profile exists, the second run prints what GitHub needs.
set -euo pipefail
REPO=${REPO:-Josematosjr@341621279/GlobeSMP@1511898205} # how GitHub names this repository to Azure, with its fixed numbers
GROUP=globe-signing; PLACE=eastus; ENDPOINT=eus.codesigning.azure.net; APP=globe-releases
export AZURE_EXTENSION_USE_DYNAMIC_INSTALL=yes_without_prompt AZURE_CORE_ONLY_SHOW_ERRORS=true
az() { command az "$@" < /dev/null; }
part() { echo; echo "== $*"; }

sub=$(az account show --query id -o tsv); tenant=$(az account show --query tenantId -o tsv)
part "Subscription: $(az account show --query name -o tsv)"
az extension add --name artifact-signing --upgrade
if [ "$(az provider show -n Microsoft.CodeSigning --query registrationState -o tsv)" != Registered ]; then
  echo "Switching the signing service on. This can take a few minutes."
  az provider register -n Microsoft.CodeSigning --wait
fi
[ "$(az group exists -n $GROUP)" = true ] || az group create -n $GROUP -l $PLACE -o none
account=$(az artifact-signing list -g $GROUP --query '[0].name' -o tsv)
if [ -z "$account" ]; then
  account=globesmp$((RANDOM % 9000 + 1000)) # the name has to be unique in the whole world
  az artifact-signing create -g $GROUP -n "$account" -l $PLACE --sku Basic -o none
fi
echo "Signing account: $account"
scope=/subscriptions/$sub/resourceGroups/$GROUP/providers/Microsoft.CodeSigning/codeSigningAccounts/$account
allow() { # allow <who> <User|ServicePrincipal> <role> <where>
  [ -n "$(az role assignment list --assignee "$1" --role "$3" --scope "$4" --query '[0].id' -o tsv)" ] ||
    az role assignment create --assignee-object-id "$1" --assignee-principal-type "$2" --role "$3" --scope "$4" -o none
}
allow "$(az ad signed-in-user show --query id -o tsv)" User "Artifact Signing Identity Verifier" "$scope"

profile=$(az artifact-signing certificate-profile list -g $GROUP --account-name "$account" --query "[?profileType=='PublicTrust'].name | [0]" -o tsv)
if [ -z "$profile" ]; then
  part "Next: prove who you are, then make the certificate profile"
  echo "Open this page and follow the steps you got: https://portal.azure.com/#resource$scope"
  echo "Then paste the same command here again."
  exit 0
fi

part "Letting GitHub sign, only from the main branch of this repository"
client=$(az ad app list --display-name $APP --query '[0].appId' -o tsv)
[ -n "$client" ] || client=$(az ad app create --display-name $APP --query appId -o tsv)
robot=$(az ad sp list --filter "appId eq '$client'" --query '[0].id' -o tsv)
[ -n "$robot" ] || robot=$(az ad sp create --id "$client" --query id -o tsv)
[ -n "$(az ad app federated-credential list --id "$client" --query "[?name=='main'].name" -o tsv)" ] ||
  az ad app federated-credential create --id "$client" -o none --parameters \
    "{\"name\":\"main\",\"issuer\":\"https://token.actions.githubusercontent.com\",\"subject\":\"repo:$REPO:ref:refs/heads/main\",\"audiences\":[\"api://AzureADTokenExchange\"]}"
allow "$robot" ServicePrincipal "Artifact Signing Certificate Profile Signer" "$scope/certificateProfiles/$profile"

part "Done. Copy these lines to Claude. None of them is a password."
printf '%s = %s\n' AZURE_CLIENT_ID "$client" AZURE_TENANT_ID "$tenant" AZURE_SUBSCRIPTION_ID "$sub" \
  SIGN_ENDPOINT "$ENDPOINT" SIGN_PROFILE "$profile" SIGN_ACCOUNT "$account"
