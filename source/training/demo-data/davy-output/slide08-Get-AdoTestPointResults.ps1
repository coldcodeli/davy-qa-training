# 讀取 Azure DevOps 手動測試點的最新結果與測試設定（僅 GET，唯讀，不做任何更新）
# 需求：已執行 az login，並可使用 az account get-access-token
# 資源：499b84ac-1321-427f-aa17-267ca6975798 (Azure DevOps)

param(
    [string]$Organization = "azurecsi",
    [string]$Project      = "Dev",
    [int]$PlanId          = 3305431,
    [int]$SuiteId         = 3390201,
    [string]$ApiVersion   = "7.0",
    [string]$Resource     = "499b84ac-1321-427f-aa17-267ca6975798"
)

# --- 取得存取權杖（與 az account get-access-token 相同）---
$tokenJson = az account get-access-token --resource $Resource | ConvertFrom-Json
$headers   = @{ Authorization = "Bearer $($tokenJson.accessToken)" }
$Base      = "https://dev.azure.com/$Organization/$Project/_apis/test"

# --- 取得該套件下的所有測試點 ---
$pointsUrl = "$Base/Plans/$PlanId/suites/$SuiteId/points?api-version=$ApiVersion"
$points    = Invoke-RestMethod -Method Get -Uri $pointsUrl -Headers $headers

# --- 取得套件中的測試設定（由 pointAssignments 的 configuration）---
$suiteUrl  = "$Base/Plans/$PlanId/suites/$SuiteId?api-version=$ApiVersion"
$suite     = Invoke-RestMethod -Method Get -Uri $suiteUrl -Headers $headers
$tcConfig  = @{}
foreach ($tc in $suite.value) {
    if ($tc.pointAssignments.configuration) {
        $tcConfig[$tc.testCase.id] = "$($tc.pointAssignments[0].configuration.id)  $($tc.pointAssignments[0].configuration.name)"
    }
}

# --- 整理每個測試點的最新結果與測試設定 ---
$results = foreach ($p in $points.value) {
    $tcId   = $p.testCase.id
    $tcName = $p.testCase.name
    $cfg    = if ($tcConfig.ContainsKey($tcId)) { $tcConfig[$tcId] } else { "未指派" }

    # ADO 用 result id "100000" 表示該測試點尚未有任何結果（未執行）
    $last   = $p.lastResult
    if ($last -and $last.id -ne "100000") {
        $resultSummary = "結果 ID $($last.id) (請再以 Runs/{runId}/results 查詢詳細狀態)"
    } else {
        $resultSummary = "無結果 (未執行)"
    }

    [PSCustomObject]@{
        測試點ID      = $p.id
        測試案例ID    = $tcId
        測試案例名稱  = $tcName
        測試設定      = $cfg
        最新結果      = $resultSummary
    }
}

$results | Format-Table -AutoSize
