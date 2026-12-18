package jp.interest.cctv301.billing;

import android.app.Activity;
import android.util.Base64;
import com.gaa.sdk.iap.AcknowledgeParams;
import com.gaa.sdk.iap.IapResult;
import com.gaa.sdk.iap.ProductDetailsParams;
import com.gaa.sdk.iap.PurchaseClient;
import com.gaa.sdk.iap.PurchaseClientStateListener;
import com.gaa.sdk.iap.PurchaseData;
import com.gaa.sdk.iap.PurchaseFlowParams;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.KeyFactory;
import java.security.PublicKey;
import java.security.Signature;
import java.security.spec.X509EncodedKeySpec;
import java.util.Collections;
import java.util.List;
import java.util.concurrent.ConcurrentLinkedQueue;
import org.godotengine.godot.Dictionary;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

public final class OneStoreBilling extends GodotPlugin {
    private static final String INAPP = PurchaseClient.ProductType.INAPP;
    private final ConcurrentLinkedQueue<Dictionary> events = new ConcurrentLinkedQueue<>();
    private PurchaseClient client;
    private PublicKey verificationKey;
    private String productId;
    private boolean purchasing;

    public OneStoreBilling(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "CctvOneStoreBilling";
    }

    @UsedByGodot
    public void initialize(String publicKey, String sku) {
        runOnUiThread(() -> {
            if (client != null || publicKey.isEmpty()) {
                return;
            }
            productId = sku;
            try {
                verificationKey = KeyFactory.getInstance("RSA").generatePublic(
                    new X509EncodedKeySpec(Base64.decode(publicKey, Base64.DEFAULT)));
            } catch (GeneralSecurityException | IllegalArgumentException error) {
                return;
            }
            client = PurchaseClient.newBuilder(getContext())
                .setBase64PublicKey(publicKey)
                .setListener((result, purchases) -> runOnUiThread(() -> purchaseResult(result, purchases)))
                .build();
        });
    }

    @UsedByGodot
    public Dictionary nextEvent() {
        Dictionary event = events.poll();
        return event == null ? new Dictionary() : event;
    }

    @UsedByGodot
    public void requestPrice() {
        whenConnected("product_info", () -> {
            ProductDetailsParams params = ProductDetailsParams.newBuilder()
                .setProductType(INAPP)
                .setProductIdList(Collections.singletonList(productId))
                .build();
            client.queryProductDetailsAsync(params, (result, products) -> {
                if (result.isSuccess() && products != null) {
                    for (var product : products) {
                        if (productId.equals(product.getProductId())) {
                            Dictionary event = event("product_info", "ok");
                            event.put("price", product.getPrice());
                            events.add(event);
                            return;
                        }
                    }
                }
                events.add(event("product_info", "error"));
            });
        });
    }

    @UsedByGodot
    public void purchaseProduct() {
        whenConnected("purchase", () -> {
            Activity activity = getActivity();
            if (activity == null || purchasing) {
                events.add(event("purchase", "error"));
                return;
            }
            purchasing = true;
            IapResult result = client.launchPurchaseFlow(activity, PurchaseFlowParams.newBuilder()
                .setProductType(INAPP)
                .setProductId(productId)
                .setQuantity(1)
                .build());
            if (!result.isSuccess()) {
                purchaseResult(result, null);
            }
        });
    }

    @UsedByGodot
    public void restoreProducts() {
        whenConnected("restore", () -> client.queryPurchasesAsync(INAPP, (result, purchases) ->
            runOnUiThread(() -> {
                if (!result.isSuccess()) {
                    events.add(event("restore", "error"));
                    return;
                }
                PurchaseData purchase = findPurchasedProduct(purchases);
                if (purchase == null) {
                    events.add(event("restore", "completed"));
                    return;
                }
                acknowledge(purchase, "restore");
            })));
    }

    private void purchaseResult(IapResult result, List<PurchaseData> purchases) {
        if (!purchasing) {
            return;
        }
        purchasing = false;
        PurchaseData purchase = result.isSuccess() ? findPurchasedProduct(purchases) : null;
        if (purchase == null) {
            events.add(event("purchase", "error"));
            return;
        }
        acknowledge(purchase, "purchase");
    }

    private PurchaseData findPurchasedProduct(List<PurchaseData> purchases) {
        if (purchases == null) {
            return null;
        }
        for (PurchaseData purchase : purchases) {
            if (productId.equals(purchase.getProductId())
                    && getContext().getPackageName().equals(purchase.getPackageName())
                    && purchase.getPurchaseState() == PurchaseData.PurchaseState.PURCHASED
                    && hasValidSignature(purchase)) {
                return purchase;
            }
        }
        return null;
    }

    private boolean hasValidSignature(PurchaseData purchase) {
        if (purchase.getOriginalJson() == null || purchase.getSignature() == null) {
            return false;
        }
        try {
            Signature verifier = Signature.getInstance("SHA512withRSA");
            verifier.initVerify(verificationKey);
            verifier.update(purchase.getOriginalJson().getBytes(StandardCharsets.UTF_8));
            return verifier.verify(Base64.decode(purchase.getSignature(), Base64.DEFAULT));
        } catch (GeneralSecurityException | IllegalArgumentException error) {
            return false;
        }
    }

    private void acknowledge(PurchaseData purchase, String type) {
        if (purchase.isAcknowledged()) {
            deliver(type);
            return;
        }
        AcknowledgeParams params = AcknowledgeParams.newBuilder().setPurchaseData(purchase).build();
        client.acknowledgeAsync(params, (result, acknowledged) -> {
            if (result.isSuccess() && acknowledged != null
                    && purchase.getPurchaseToken().equals(acknowledged.getPurchaseToken())) {
                deliver(type);
            } else {
                events.add(event(type, "error"));
            }
        });
    }

    private void deliver(String type) {
        events.add(event(type, "ok"));
        if ("restore".equals(type)) {
            events.add(event(type, "completed"));
        }
    }

    private void whenConnected(String type, Runnable operation) {
        runOnUiThread(() -> {
            if (client == null) {
                events.add(event(type, "error"));
            } else if (client.isReady()) {
                operation.run();
            } else {
                client.startConnection(new PurchaseClientStateListener() {
                    @Override
                    public void onSetupFinished(IapResult result) {
                        runOnUiThread(() -> {
                            if (result.isSuccess()) {
                                operation.run();
                            } else {
                                events.add(event(type, "error"));
                            }
                        });
                    }

                    @Override
                    public void onServiceDisconnected() {
                        if (purchasing) {
                            purchasing = false;
                            events.add(event("purchase", "error"));
                        }
                    }
                });
            }
        });
    }

    private Dictionary event(String type, String result) {
        Dictionary event = new Dictionary();
        event.put("type", type);
        event.put("result", result);
        event.put("product_id", productId);
        return event;
    }

    @Override
    public void onMainDestroy() {
        if (client != null) {
            client.endConnection();
        }
    }
}
