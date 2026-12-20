import java.lang.System;

import javax.swing.JFrame;
import javax.swing.JLabel;
import javax.swing.SwingUtilities;

public class main{

    public static void main(){

        SwingUtilities.invokeLater( () -> {


            JFrame window = new JFrame();
            window.setDefaultCloseOperation( JFrame.EXIT_ON_CLOSE );
            window.setSize( 1280, 720 );

            window.getContentPane().add( new JLabel( "Hello" ) );

            window.setVisible( true );

        });

    }

}
