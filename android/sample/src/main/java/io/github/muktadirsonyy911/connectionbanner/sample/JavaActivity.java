package io.github.muktadirsonyy911.connectionbanner.sample;

import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;
import android.view.Gravity;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.TextView;

import io.github.muktadirsonyy911.connectionbanner.ConnectionBanner;
import io.github.muktadirsonyy911.connectionbanner.core.ConnectionListener;
import io.github.muktadirsonyy911.connectionbanner.okhttp.ConnectionInterceptor;

import java.io.IOException;

import okhttp3.Call;
import okhttp3.Callback;
import okhttp3.OkHttpClient;
import okhttp3.Request;
import okhttp3.Response;

/** Java and plain Views. The banner needs no code here. */
public class JavaActivity extends Activity {
    private final OkHttpClient client = new OkHttpClient.Builder()
            .addInterceptor(new ConnectionInterceptor(ConnectionBanner.getMonitor()))
            .build();
    private TextView text;
    private final ConnectionListener listener = state -> text.setText(
            state.getStatus().getWireName() + "\nreconnects: " + state.getReconnectCount());

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        text = new TextView(this);
        text.setGravity(Gravity.CENTER);

        Button call = new Button(this);
        call.setText("Call the API");
        call.setOnClickListener(v -> callApi());

        Button compose = new Button(this);
        compose.setText("Open the Compose screen");
        compose.setOnClickListener(v -> startActivity(new Intent(this, ComposeActivity.class)));

        LinearLayout layout = new LinearLayout(this);
        layout.setOrientation(LinearLayout.VERTICAL);
        layout.setGravity(Gravity.CENTER);
        layout.addView(text);
        layout.addView(call);
        layout.addView(compose);
        setContentView(layout);
    }

    @Override
    protected void onStart() {
        super.onStart();
        ConnectionBanner.getMonitor().addListener(listener);
    }

    @Override
    protected void onStop() {
        ConnectionBanner.getMonitor().removeListener(listener);
        super.onStop();
    }

    private void callApi() {
        Request request = new Request.Builder().url("https://example.com/").build();
        client.newCall(request).enqueue(new Callback() {
            @Override
            public void onFailure(Call call, IOException e) {
                // The interceptor has told the monitor already.
            }

            @Override
            public void onResponse(Call call, Response response) {
                response.close();
            }
        });
    }
}
