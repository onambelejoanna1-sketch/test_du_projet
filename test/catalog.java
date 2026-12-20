package test;

import java.awt.BorderLayout;
import java.awt.Color;
import java.awt.Component;
import java.awt.Dimension;
import java.awt.FlowLayout;
import java.awt.Font;
import java.awt.GridBagConstraints;
import java.awt.GridBagLayout;
import java.awt.Insets;
import java.awt.event.WindowAdapter;
import java.awt.event.WindowEvent;
import java.io.DataInputStream;
import java.io.DataOutputStream;
import java.io.IOException;
import java.net.InetSocketAddress;
import java.net.Socket;
import java.util.ArrayList;
import java.util.List;
import javax.swing.AbstractCellEditor;
import javax.swing.BorderFactory;
import javax.swing.BoxLayout;
import javax.swing.JButton;
import javax.swing.JCheckBox;
import javax.swing.JFrame;
import javax.swing.JLabel;
import javax.swing.JOptionPane;
import javax.swing.JPanel;
import javax.swing.JScrollPane;
import javax.swing.JSpinner;
import javax.swing.JTable;
import javax.swing.JTextArea;
import javax.swing.JTextField;
import javax.swing.SpinnerNumberModel;
import javax.swing.SwingUtilities;
import javax.swing.SwingWorker;
import javax.swing.table.DefaultTableModel;
import javax.swing.table.TableCellEditor;
import javax.swing.table.TableCellRenderer;

public class catalog extends JFrame {

    private static final String DEFAULT_HOST = "127.0.0.1";
    private static final int DEFAULT_PORT = 13000;

    private final JTextField host_field = new JTextField(DEFAULT_HOST, 12);
    private final JTextField port_field = new JTextField(String.valueOf(DEFAULT_PORT), 6);
    private final JSpinner famille_spinner = new JSpinner(new SpinnerNumberModel(0L, -1_000_000L, 1_000_000L, 1L));
    private final JButton connect_button = new JButton("Connect");
    private final JButton disconnect_button = new JButton("Disconnect");
    private final JButton refresh_button = new JButton("OBTENIR_LISTE_ARTICLES");
    private final JLabel status_label = new JLabel("Disconnected");

    private final DefaultTableModel table_model = new DefaultTableModel(
            new Object[]{"ID", "Designation", "Genre", "Prix HT", "Unite", "Famille", "Edit", "Delete"}, 0
    ) {
        @Override
        public boolean isCellEditable( int row, int column ) {
            return column == 6 || column == 7;
        }
    };

    private final JTable catalog_table = new JTable(table_model);
    private final List<ArticleRecord> articles = new ArrayList<>();

    // Edit panel components
    private final JPanel edit_panel = new JPanel(new GridBagLayout());
    private final JTextField edit_id_field = new JTextField(10);
    private final JTextField edit_nom_field = new JTextField(20);
    private final JSpinner edit_genre_spinner = new JSpinner(new SpinnerNumberModel(0, -128, 127, 1));
    private final JSpinner edit_prix_spinner = new JSpinner(new SpinnerNumberModel(0L, 0L, Long.MAX_VALUE, 100L));
    private final JSpinner edit_unite_spinner = new JSpinner(new SpinnerNumberModel(0L, 0L, Long.MAX_VALUE, 1L));
    private final JSpinner edit_famille_spinner = new JSpinner(new SpinnerNumberModel(0L, 0L, Long.MAX_VALUE, 1L));
    private final JButton fetch_one_button = new JButton("OBTENIR_ARTICLE");
    private final JButton save_edit_button = new JButton("MODIFIER_ARTICLE");
    private final JButton cancel_edit_button = new JButton("Close");

    private final JTextArea wire_log = new JTextArea(6, 60);

    private Socket socket;
    private DataInputStream in;
    private DataOutputStream out;
    private final Object io_lock = new Object();

    private static class ArticleRecord {
        long id;
        String designation;
        byte genre;
        long prix;
        long unite;
        long famille;

        ArticleRecord( long id, String designation, byte genre, long prix, long unite, long famille ) {
            this.id = id;
            this.designation = designation;
            this.genre = genre;
            this.prix = prix;
            this.unite = unite;
            this.famille = famille;
        }
    }

    public catalog() {
        super("Article Catalog");
        setDefaultCloseOperation(JFrame.DO_NOTHING_ON_CLOSE);
        setSize(960, 680);
        setLocationRelativeTo(null);

        init_layout();
        init_listeners();
        update_connection_state(false);
    }

    private void init_layout() {
        Font mono = new Font("JetBrains Mono", Font.PLAIN, 12);

        JPanel top_bar = new JPanel(new FlowLayout(FlowLayout.LEFT, 8, 6));
        top_bar.setBorder(BorderFactory.createTitledBorder("Server Socket"));
        top_bar.add(new JLabel("Host:"));
        top_bar.add(host_field);
        top_bar.add(new JLabel("Port:"));
        top_bar.add(port_field);
        top_bar.add(connect_button);
        top_bar.add(disconnect_button);
        top_bar.add(new JLabel("Famille:"));
        top_bar.add(famille_spinner);
        top_bar.add(refresh_button);
        status_label.setForeground(new Color(160, 30, 30));
        top_bar.add(status_label);

        catalog_table.setRowHeight(28);
        catalog_table.setFont(mono);
        catalog_table.getColumn("Edit").setCellRenderer(new ButtonRenderer("Edit"));
        catalog_table.getColumn("Edit").setCellEditor(new ActionButtonEditor("Edit", true));
        catalog_table.getColumn("Delete").setCellRenderer(new ButtonRenderer("Delete"));
        catalog_table.getColumn("Delete").setCellEditor(new ActionButtonEditor("Delete", false));

        JScrollPane table_scroll = new JScrollPane(catalog_table);
        table_scroll.setBorder(BorderFactory.createTitledBorder("Articles"));

        edit_panel.setBorder(BorderFactory.createTitledBorder("Edit Article (MODIFIER_ARTICLE)"));
        edit_panel.setVisible(false);
        edit_id_field.setEditable(false);

        GridBagConstraints gbc = new GridBagConstraints();
        gbc.insets = new Insets(4, 6, 4, 6);
        gbc.anchor = GridBagConstraints.WEST;

        gbc.gridx = 0; gbc.gridy = 0;
        edit_panel.add(new JLabel("ID:"), gbc);
        gbc.gridx = 1;
        edit_panel.add(edit_id_field, gbc);

        gbc.gridx = 2;
        edit_panel.add(new JLabel("Designation:"), gbc);
        gbc.gridx = 3;
        edit_panel.add(edit_nom_field, gbc);

        gbc.gridx = 0; gbc.gridy = 1;
        edit_panel.add(new JLabel("Genre (byte):"), gbc);
        gbc.gridx = 1;
        edit_panel.add(edit_genre_spinner, gbc);

        gbc.gridx = 2;
        edit_panel.add(new JLabel("Prix HT (long):"), gbc);
        gbc.gridx = 3;
        edit_panel.add(edit_prix_spinner, gbc);

        gbc.gridx = 0; gbc.gridy = 2;
        edit_panel.add(new JLabel("Unite (long):"), gbc);
        gbc.gridx = 1;
        edit_panel.add(edit_unite_spinner, gbc);

        gbc.gridx = 2;
        edit_panel.add(new JLabel("Famille (long):"), gbc);
        gbc.gridx = 3;
        edit_panel.add(edit_famille_spinner, gbc);

        JPanel edit_actions = new JPanel(new FlowLayout(FlowLayout.LEFT, 8, 2));
        edit_actions.add(fetch_one_button);
        edit_actions.add(save_edit_button);
        edit_actions.add(cancel_edit_button);

        gbc.gridx = 0; gbc.gridy = 3; gbc.gridwidth = 4;
        edit_panel.add(edit_actions, gbc);

        wire_log.setEditable(false);
        wire_log.setFont(mono);
        JScrollPane log_scroll = new JScrollPane(wire_log);
        log_scroll.setBorder(BorderFactory.createTitledBorder("Wire Log"));
        log_scroll.setPreferredSize(new Dimension(0, 140));

        JPanel center_stack = new JPanel();
        center_stack.setLayout(new BoxLayout(center_stack, BoxLayout.Y_AXIS));
        center_stack.add(table_scroll);
        center_stack.add(edit_panel);

        setLayout(new BorderLayout(6, 6));
        add(top_bar, BorderLayout.NORTH);
        add(center_stack, BorderLayout.CENTER);
        add(log_scroll, BorderLayout.SOUTH);
    }

    private void init_listeners() {
        connect_button.addActionListener(e -> connect_to_server());
        disconnect_button.addActionListener(e -> disconnect_from_server(true));
        refresh_button.addActionListener(e -> request_article_list());

        fetch_one_button.addActionListener(e -> request_single_article());
        save_edit_button.addActionListener(e -> send_modify_article());
        cancel_edit_button.addActionListener(e -> edit_panel.setVisible(false));

        addWindowListener(new WindowAdapter() {
            @Override
            public void windowClosing( WindowEvent e ) {
                disconnect_from_server(true);
                dispose();
                System.exit(0);
            }
        });
    }

    private void update_connection_state( boolean connected ) {
        connect_button.setEnabled(!connected);
        host_field.setEnabled(!connected);
        port_field.setEnabled(!connected);
        disconnect_button.setEnabled(connected);
        refresh_button.setEnabled(connected);
        save_edit_button.setEnabled(connected);
        fetch_one_button.setEnabled(connected);

        if (connected) {
            status_label.setText("Connected");
            status_label.setForeground(new Color(25, 125, 45));
        } else {
            status_label.setText("Disconnected");
            status_label.setForeground(new Color(160, 30, 30));
        }
    }

    private void append_log( String line ) {
        SwingUtilities.invokeLater(() -> {
            wire_log.append(line + "\n");
            wire_log.setCaretPosition(wire_log.getDocument().getLength());
        });
    }

    private void connect_to_server() {
        String host = host_field.getText().trim();
        int port;
        try {
            port = Integer.parseInt(port_field.getText().trim());
        } catch (NumberFormatException ex) {
            JOptionPane.showMessageDialog(this, "Invalid port number.", "Input Error", JOptionPane.ERROR_MESSAGE);
            return;
        }

        connect_button.setEnabled(false);
        append_log("-> Connecting to " + host + ":" + port + "...");

        new SwingWorker<Void, Void>() {
            @Override
            protected Void doInBackground() throws Exception {
                synchronized (io_lock) {
                    close_quietly();
                    Socket s = new Socket();
                    s.connect(new InetSocketAddress(host, port), 4000);
                    socket = s;
                    in = new DataInputStream(s.getInputStream());
                    out = new DataOutputStream(s.getOutputStream());
                }
                return null;
            }

            @Override
            protected void done() {
                try {
                    get();
                    update_connection_state(true);
                    append_log("<- Socket connected.");
                    request_article_list();
                } catch (Exception ex) {
                    update_connection_state(false);
                    append_log("! Connect failed: " + ex.getMessage());
                    JOptionPane.showMessageDialog(catalog.this, "Connection failed: " + ex.getMessage(),
                            "Socket Error", JOptionPane.ERROR_MESSAGE);
                }
            }
        }.execute();
    }

    private void disconnect_from_server( boolean send_deconnexion ) {
        new SwingWorker<Void, Void>() {
            @Override
            protected Void doInBackground() {
                synchronized (io_lock) {
                    if (send_deconnexion && out != null && socket != null && !socket.isClosed()) {
                        try {
                            out.writeUTF("DECONNEXION");
                            out.flush();
                            append_log("-> Sent DECONNEXION");
                        } catch (IOException ignored) {
                        }
                    }
                    close_quietly();
                }
                return null;
            }

            @Override
            protected void done() {
                update_connection_state(false);
                append_log("<- Disconnected.");
            }
        }.execute();
    }

    private void close_quietly() {
        try {
            if (in != null) in.close();
        } catch (IOException ignored) {
        }
        try {
            if (out != null) out.close();
        } catch (IOException ignored) {
        }
        try {
            if (socket != null) socket.close();
        } catch (IOException ignored) {
        }
        in = null;
        out = null;
        socket = null;
    }

    private void request_article_list() {
        long famille = ((Number) famille_spinner.getValue()).longValue();
        refresh_button.setEnabled(false);
        append_log("-> OBTENIR_LISTE_ARTICLES (famille=" + famille + ")");

        new SwingWorker<List<ArticleRecord>, Void>() {
            @Override
            protected List<ArticleRecord> doInBackground() throws Exception {
                synchronized (io_lock) {
                    ensure_connected();
                    out.writeUTF("OBTENIR_LISTE_ARTICLES");
                    out.writeLong(famille);
                    out.flush();

                    byte status = in.readByte();
                    long count = in.readLong();
                    List<ArticleRecord> parsed = new ArrayList<>();

                    for (long i = 0; i < count; i++) {
                        String raw = in.readUTF();
                        parsed.add(parse_article_string(i + 1, raw, famille));
                    }
                    append_log("<- OBTENIR_LISTE_ARTICLES status=" + status + ", count=" + count);
                    return parsed;
                }
            }

            @Override
            protected void done() {
                refresh_button.setEnabled(socket != null && socket.isConnected());
                try {
                    List<ArticleRecord> loaded = get();
                    articles.clear();
                    articles.addAll(loaded);
                    reload_table();
                } catch (Exception ex) {
                    handle_io_failure("OBTENIR_LISTE_ARTICLES", ex);
                }
            }
        }.execute();
    }

    private ArticleRecord parse_article_string( long fallback_id, String raw, long default_famille ) {
        // Supports either plain labels (e.g. "a") or pipe/semicolon delimited strings if your server sends them
        String[] parts = raw.split("[|;]");
        try {
            if (parts.length >= 6) {
                long id = Long.parseLong(parts[0].trim());
                String nom = parts[1].trim();
                byte genre = Byte.parseByte(parts[2].trim());
                long prix = Long.parseLong(parts[3].trim());
                long unite = Long.parseLong(parts[4].trim());
                long famille = Long.parseLong(parts[5].trim());
                return new ArticleRecord(id, nom, genre, prix, unite, famille);
            }
        } catch (NumberFormatException ignored) {
        }
        return new ArticleRecord(fallback_id, raw, (byte) 0, 0L, 0L, default_famille);
    }

    private void reload_table() {
        if (catalog_table.isEditing()) {
            catalog_table.getCellEditor().stopCellEditing();
        }
        table_model.setRowCount(0);
        for (ArticleRecord a : articles) {
            table_model.addRow(new Object[]{
                    a.id,
                    a.designation,
                    a.genre,
                    a.prix,
                    a.unite,
                    a.famille,
                    "Edit",
                    "Delete"
            });
        }
    }

    private void open_edit_panel( int row_index ) {
        if (row_index < 0 || row_index >= articles.size()) return;
        ArticleRecord rec = articles.get(row_index);
        edit_id_field.setText(String.valueOf(rec.id));
        edit_nom_field.setText(rec.designation);
        edit_genre_spinner.setValue((int) rec.genre);
        edit_prix_spinner.setValue(rec.prix);
        edit_unite_spinner.setValue(rec.unite);
        edit_famille_spinner.setValue(rec.famille);
        edit_panel.setVisible(true);
        edit_panel.revalidate();
        edit_panel.repaint();
    }

    private void request_single_article() {
        long id_article;
        try {
            id_article = Long.parseLong(edit_id_field.getText().trim());
        } catch (NumberFormatException ex) {
            JOptionPane.showMessageDialog(this, "Invalid article ID.", "Input Error", JOptionPane.ERROR_MESSAGE);
            return;
        }

        append_log("-> OBTENIR_ARTICLE (id=" + id_article + ")");
        new SwingWorker<ArticleRecord, Void>() {
            @Override
            protected ArticleRecord doInBackground() throws Exception {
                synchronized (io_lock) {
                    ensure_connected();
                    out.writeUTF("OBTENIR_ARTICLE");
                    out.writeLong(id_article);
                    out.flush();

                    byte status = in.readByte();
                    long returned_id = in.readLong();
                    String nom = in.readUTF();
                    byte genre = in.readByte();
                    long prix = in.readLong();
                    long unite = in.readLong();
                    long famille = in.readLong();

                    append_log("<- OBTENIR_ARTICLE status=" + status + ", id=" + returned_id + ", nom=" + nom);
                    return new ArticleRecord(returned_id, nom, genre, prix, unite, famille);
                }
            }

            @Override
            protected void done() {
                try {
                    ArticleRecord fetched = get();
                    edit_id_field.setText(String.valueOf(fetched.id));
                    edit_nom_field.setText(fetched.designation);
                    edit_genre_spinner.setValue((int) fetched.genre);
                    edit_prix_spinner.setValue(fetched.prix);
                    edit_unite_spinner.setValue(fetched.unite);
                    edit_famille_spinner.setValue(fetched.famille);
                } catch (Exception ex) {
                    handle_io_failure("OBTENIR_ARTICLE", ex);
                }
            }
        }.execute();
    }

    private void send_modify_article() {
        long id_article;
        try {
            id_article = Long.parseLong(edit_id_field.getText().trim());
        } catch (NumberFormatException ex) {
            JOptionPane.showMessageDialog(this, "Invalid article ID.", "Input Error", JOptionPane.ERROR_MESSAGE);
            return;
        }

        String nom_article = edit_nom_field.getText();
        byte genre_article = ((Number) edit_genre_spinner.getValue()).byteValue();
        long prix = ((Number) edit_prix_spinner.getValue()).longValue();
        long unite_article = ((Number) edit_unite_spinner.getValue()).longValue();
        long famille = ((Number) edit_famille_spinner.getValue()).longValue();

        append_log("-> MODIFIER_ARTICLE (id=" + id_article + ", nom=" + nom_article + ", prix=" + prix + ")");

        new SwingWorker<Byte, Void>() {
            @Override
            protected Byte doInBackground() throws Exception {
                synchronized (io_lock) {
                    ensure_connected();
                    out.writeUTF("MODIFIER_ARTICLE");
                    out.writeLong(id_article);
                    out.writeUTF(nom_article);
                    out.writeByte(genre_article);
                    out.writeLong(prix);
                    out.writeLong(unite_article);
                    out.writeLong(famille);
                    out.flush();

                    byte status = in.readByte();
                    append_log("<- MODIFIER_ARTICLE status=" + status);
                    return status;
                }
            }

            @Override
            protected void done() {
                try {
                    byte status = get();
                    if (status == 1) {
                        for (ArticleRecord rec : articles) {
                            if (rec.id == id_article) {
                                rec.designation = nom_article;
                                rec.genre = genre_article;
                                rec.prix = prix;
                                rec.unite = unite_article;
                                rec.famille = famille;
                                break;
                            }
                        }
                        reload_table();
                    } else {
                        JOptionPane.showMessageDialog(catalog.this,
                                "Server returned status " + status, "MODIFIER_ARTICLE", JOptionPane.WARNING_MESSAGE);
                    }
                } catch (Exception ex) {
                    handle_io_failure("MODIFIER_ARTICLE", ex);
                }
            }
        }.execute();
    }

    private void confirm_and_delete_article( int row_index ) {
        if (row_index < 0 || row_index >= articles.size()) return;
        ArticleRecord rec = articles.get(row_index);

        int choice = JOptionPane.showConfirmDialog(
                this,
                "Send SUPPRIMER_ARTICLE for ID " + rec.id + " (" + rec.designation + ")?",
                "Confirm Delete",
                JOptionPane.YES_NO_OPTION
        );
        if (choice != JOptionPane.YES_OPTION) return;

        append_log("-> SUPPRIMER_ARTICLE (id=" + rec.id + ")");

        new SwingWorker<Byte, Void>() {
            @Override
            protected Byte doInBackground() throws Exception {
                synchronized (io_lock) {
                    ensure_connected();
                    out.writeUTF("SUPPRIMER_ARTICLE");
                    out.writeLong(rec.id);
                    out.flush();

                    byte status = in.readByte();
                    append_log("<- SUPPRIMER_ARTICLE status=" + status);
                    return status;
                }
            }

            @Override
            protected void done() {
                try {
                    byte status = get();
                    if (status == 1) {
                        articles.remove(row_index);
                        reload_table();
                    } else {
                        JOptionPane.showMessageDialog(catalog.this,
                                "Server returned status " + status, "SUPPRIMER_ARTICLE", JOptionPane.WARNING_MESSAGE);
                    }
                } catch (Exception ex) {
                    handle_io_failure("SUPPRIMER_ARTICLE", ex);
                }
            }
        }.execute();
    }

    private void ensure_connected() throws IOException {
        if (socket == null || socket.isClosed() || !socket.isConnected() || in == null || out == null) {
            throw new IOException("Not connected to server.");
        }
    }

    private void handle_io_failure( String op, Exception ex ) {
        append_log("! " + op + " error: " + ex.getMessage());
        synchronized (io_lock) {
            close_quietly();
        }
        update_connection_state(false);
    }

    private static class ButtonRenderer extends JButton implements TableCellRenderer {
        ButtonRenderer( String label ) {
            super(label);
            setOpaque(true);
        }

        @Override
        public Component getTableCellRendererComponent( JTable table, Object value,
                                                          boolean isSelected, boolean hasFocus,
                                                          int row, int column ) {
            setText(value == null ? getText() : value.toString());
            return this;
        }
    }

    private class ActionButtonEditor extends AbstractCellEditor implements TableCellEditor {
        private final JButton button;
        private final boolean is_edit;
        private int current_row = -1;

        ActionButtonEditor( String label, boolean is_edit ) {
            this.button = new JButton(label);
            this.is_edit = is_edit;
            this.button.setOpaque(true);
            this.button.addActionListener(e -> {
                int row = current_row;
                fireEditingStopped();
                if (is_edit) {
                    open_edit_panel(row);
                } else {
                    confirm_and_delete_article(row);
                }
            });
        }

        @Override
        public Component getTableCellEditorComponent( JTable table, Object value,
                                                        boolean isSelected, int row, int column ) {
            current_row = row;
            button.setText(value == null ? button.getText() : value.toString());
            return button;
        }

        @Override
        public Object getCellEditorValue() {
            return button.getText();
        }
    }

    public static void main( String[] args ) {
        SwingUtilities.invokeLater(() -> new catalog().setVisible(true));
    }
}
